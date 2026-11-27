# Match System Spec

> Source of truth for the match system. Supersedes the earlier draft kept outside the repo (Nov 15, 2026): migration numbers and the privacy parameter changed since then.
> Thesis and motivation: see "Why this project exists" in [`CLAUDE.md`](../CLAUDE.md).

## 1. What it adds

A second, read-only schema (`taxonomy`) holding official occupations and their requirements, plus SQL functions that compare each user's evidence against them. The `career` schema stays the source of user data.

Delivers, each with its explanation: **coverage** per occupation, **composition** of the profile, **missing requirements** (skills to complete), **excess** (good-to-haves), and a **suggested seniority** band.

Does not change: user ownership of career names and pillars, the privacy model, drag-and-drop ordering.

## 2. Principles (non-negotiable)

1. **Official data first.** Every requirement value comes from the highest tier available and stores its tier:
   1. `official`: government or intergovernmental classifications (O\*NET, ESCO, CUOC).
   2. `institutional`: other objective professional or institutional sources, only when official data has no value.
   3. `suggested`: values from documented research, only when neither tier has data; always labeled "suggested" in every output and UI.

   A suggested value is replaced as soon as an official or institutional one exists. Results report `uses_suggested_data`.
2. **Thesis validation uses official + institutional data only.** Results that include suggested data are reported separately.
3. **Deterministic, explainable core.** Every number traces back to evidence rows and a versioned parameter set. Language models may only sit at the edges (reading free text, writing explanations), never decide a match.
4. **Parameters are data.** All weights and thresholds live in `career.scoring_params` (versioned). Every result records the `params_version` it used.
5. **Privacy by audience** (see section 7). Every function takes the audience; nothing is filtered in the frontend.

## 3. Sources

| Source | Publisher | Use |
| --- | --- | --- |
| O\*NET (database 30.x, Creative Commons) | US Department of Labor | Primary: occupations, requirements, importance, Hot / In Demand technology flags, alternate titles |
| ESCO | European Commission | Multilingual labels (Spanish), European view; added after the first gate |
| CUOC | DANE, Colombia (Decree 654 of 2021) | Colombian occupations, linked through ISCO; added after the first gate |
| Lightcast Open Skills | Lightcast (private) | Optional, institutional tier at most; commercial license terms still to confirm |

O\*NET and ESCO percentages are never ranked against each other (different granularity and scales). Each pillar shows its source and requirement count, e.g. `87% · O*NET · 21 of 24 requirements`.

## 4. New schema: `taxonomy` (reference data, never written by users)

| Table | Purpose | Key columns |
| --- | --- | --- |
| `sources` | One row per taxonomy + version | `code` (onet, esco, cuoc, lightcast), `version`, `license`, `url`, `tier`, `imported_at` |
| `occupations` | Official occupations | `source_id`, `code`, `title`, `description`, `isco_code`; unique (`source_id`, `code`) |
| `occupation_titles` | Alternate / reported titles per language | `occupation_id`, `title`, `lang`, `kind` (alternate, reported) |
| `elements` | Requirement items | `source_id`, `code`, `name`, `element_type` (skill, knowledge, technology, tool, ability), `lang` |
| `occupation_requirements` | What each occupation needs | `occupation_id`, `element_id`, `importance` (0–1), `raw_importance`, `is_hot`, `is_in_demand`, `provenance`, `reference` |
| `catalog_mappings` | Crosswalk platform catalog → official elements | `element_id`, `technology_id` XOR `skill_id`, `confidence` (0–1), `method` (manual, embedding, import), `note` |
| `occupation_links` | Equivalences between sources | `from_occupation_id`, `to_occupation_id`, `via` (isco, manual), `relation` (exact, broader, narrower) |

```sql
CREATE TABLE taxonomy.occupation_requirements (
    occupation_id  uuid NOT NULL REFERENCES taxonomy.occupations(id) ON DELETE CASCADE,
    element_id     uuid NOT NULL REFERENCES taxonomy.elements(id)    ON DELETE CASCADE,
    importance     numeric(4,3) NOT NULL CHECK (importance BETWEEN 0 AND 1),
    raw_importance numeric,          -- value as published, for traceability
    is_hot         boolean NOT NULL DEFAULT false,
    is_in_demand   boolean NOT NULL DEFAULT false,
    provenance     text NOT NULL CHECK (provenance IN ('official','institutional','suggested')),
    reference      text NOT NULL,     -- citation or URL behind the value
    PRIMARY KEY (occupation_id, element_id)
);

CREATE TABLE taxonomy.catalog_mappings (
    element_id    uuid NOT NULL REFERENCES taxonomy.elements(id) ON DELETE CASCADE,
    technology_id uuid REFERENCES career.technologies(id) ON DELETE CASCADE,
    skill_id      uuid REFERENCES career.skills(id)       ON DELETE CASCADE,
    confidence    numeric(3,2) NOT NULL CHECK (confidence BETWEEN 0 AND 1),
    method        text NOT NULL CHECK (method IN ('manual','embedding','import')),
    note          text,
    CONSTRAINT exactly_one_target CHECK (num_nonnulls(technology_id, skill_id) = 1)
);
```

**Technology importance.** O\*NET does not rate technologies; its Hot / In Demand flags are official signals. Converting them to a 0–1 weight (In Demand 1.0, Hot 0.8, listed only 0.5) is a documented transformation from `scoring_params`, so it stays `official`. Technologies no official or institutional source covers get a `suggested` weight.

## 5. Changes to existing tables

| Table | Change | Why |
| --- | --- | --- |
| `professional_pillars` | Add `occupation_id uuid NULL` → `taxonomy.occupations`, and `pillar_kind` (taxonomy, custom) | A pillar is an official occupation (suggested, accepted by the user) or a custom one labeled "custom, no official source" |
| `pillars_technologies`, `pillars_skills` | Unchanged for custom pillars; taxonomy pillars read requirements from `taxonomy.occupation_requirements` through a view | Users cannot silently edit official importance |
| `master_career_paths` | Add `declared_seniority` (nullable; Entry, Junior, Mid, Senior, Lead) | Career name and final seniority are the user's decision |
| `career.scoring_params` | New: `version`, `params jsonb`, `created_at`, `note` | Reproducible results |

Suggested-pillar flow: engine lists occupations with coverage → user accepts one → pillar created with `pillar_kind = 'taxonomy'` → user groups pillars under a career path they name.

## 6. Functions

### Evidence

```sql
career.user_evidence(p_user_id uuid, p_audience text)
RETURNS TABLE (item_type text, item_id uuid, evidence numeric, strength numeric,
               years numeric, last_used date, source_count int,
               has_unrated boolean, sources jsonb)
```

- **Strength:** weighted average of relevance (1–10) × mastery (1–5) over evidence rows, weighted by evidence kind. Unrated mastery uses the neutral value and sets `has_unrated`.
- **Years:** project and experience periods merged with `range_agg`, so overlaps count once. Education and certifications add strength, not years.
- **Recency:** decay on time since `last_used`.
- **Evidence (0–1):** weighted mix of strength, years and recency.
- Reads **all four** evidence sources (projects, experiences, educations, certifications). Today's queries read projects only (known issue 4).

```sql
-- Merged years of use per item (PostgreSQL 14+)
WITH spans AS (
    SELECT e.user_id, et.technology_id AS item_id,
           daterange(e.start_date, COALESCE(e.end_date, CURRENT_DATE), '[]') AS span
    FROM career.experiences e
    JOIN career.experiences_technologies et ON et.experience_id = e.id
    UNION ALL
    SELECT p.user_id, pt.technology_id,
           daterange(p.start_date, COALESCE(p.end_date, CURRENT_DATE), '[]')
    FROM career.projects p
    JOIN career.projects_technologies pt ON pt.project_id = p.id
),
merged AS (
    SELECT user_id, item_id, range_agg(span) AS periods
    FROM spans GROUP BY user_id, item_id
)
SELECT user_id, item_id,
       (SELECT SUM(upper(r) - lower(r)) FROM unnest(periods) AS r) / 365.25 AS years
FROM merged;
```

### Coverage and gaps

```sql
taxonomy.occupation_match(p_user_id uuid, p_audience text, p_occupation_ids uuid[] DEFAULT NULL)
RETURNS TABLE (occupation_id uuid, source text, code text, title text,
               coverage numeric, requirements_total int, requirements_met int,
               missing jsonb, explanation jsonb, uses_suggested_data boolean, params_version int)
```

- Evidence for a requirement = highest evidence among catalog items mapped to it × mapping `confidence`. Unmapped requirements score 0 and are listed as unmappable, never hidden.
- Coverage = importance-weighted average of requirement evidence: `Σ w_r · e_{u,r} / Σ w_r`.
- Met = evidence ≥ threshold; always reported as "21 of 24" next to the percentage.
- Missing = unmet requirements ordered by importance × (1 − evidence).

### Composition and excess

`career.profile_composition(p_user_id uuid, p_audience text)`: take the top N occupations by coverage; share each item's evidence among them in proportion to its importance in each; evidence no candidate requires goes to "other" (excess → good-to-haves); normalize so occupations + other = 100%.

Coverage and composition are **different measures** and must be labeled separately in the UI: coverages are independent (do not sum to 100%), composition always sums to 100%.

### Suggested seniority

`career.suggest_seniority(p_user_id uuid, p_occupation_id uuid)` → band + reasons. Levels: **Entry → Junior → Mid → Senior → Lead**. Inputs: merged professional years, years with the occupation's most important items, highest project scope (`system` > `component`), mastery on core requirements. Thresholds live in `scoring_params` and are calibrated in phase 3. The user's `declared_seniority` is the final word; recruiter views show both.

### API output shape (illustrative values)

```json
{
  "occupation": { "source": "onet", "code": "15-1255.00", "title": "Web and Digital Interface Designers" },
  "coverage": 0.87,
  "requirements": { "met": 21, "total": 24 },
  "missing": [ { "element": "Usability testing", "importance": 0.82, "evidence": 0.10, "provenance": "official" } ],
  "explanation": [ { "element": "Figma", "evidence": 0.91, "backed_by": ["project:Portfolio v2"] } ],
  "uses_suggested_data": false,
  "seniority": { "suggested": "senior", "declared": null, "reasons": ["5.2 merged years", "2 system-level projects"] },
  "params_version": 1
}
```

## 7. Privacy model (implemented)

| Audience | Who | Sees |
| --- | --- | --- |
| `owner` | The user (needs authentication, not built yet) | Everything |
| `shared` | Request with a valid share token | `public` + `unlisted` |
| `public` | Everyone else, recruiter search | `public` only |

Rule applied to every table with `visibility_level`:

```sql
(audience = 'owner' OR x.visibility_level = 'public'
 OR (audience = 'shared' AND x.visibility_level = 'unlisted'))
```

- Unknown audience values behave like `public` (fail closed).
- Recursive queries stop at the first hidden node, so a hidden node cuts off its whole branch.
- `share_token` is returned to the owner only. The API reads it from the `X-Share-Token` header, never the URL, and never logs it.
- New items default to `private` (migration 000002).
- Still to build: recruiter search is **opt-in**; community statistics count opted-in users only and never show a figure from fewer than 10 people; optional row-level security as a second net.

## 8. Scoring parameters, version 1

| Parameter | Value |
| --- | --- |
| Neutral mastery for unrated evidence | 3 (of 5) |
| Evidence weight by kind | Project 1.0 · Experience 1.0 · Certification 0.7 · Education 0.6 |
| Evidence mix | Strength 0.5 · Years 0.3 · Recency 0.2 |
| Years for full credit | 5 |
| Recency half-life | 3 years since last use |
| Technology importance from O\*NET flags | In Demand 1.0 · Hot 0.8 · Listed only 0.5 |
| Requirement counts as met | Evidence ≥ 0.5 |
| Occupations considered for composition | Top 5 by coverage |
| Seniority thresholds | To be proposed and calibrated in phase 3 |

## 9. Migration plan (numbers updated)

Numbers shifted by one on 2026-11-27: 000003 is `integrity` (known issues 7–10).

| Step | Migration / artifact | Content |
| --- | --- | --- |
| 1 | 000004 `taxonomy_schema` | Schema `taxonomy` + its seven tables; down drops the schema |
| 2 | 000005 `scoring_params` | Versioned table + version 1 (section 8) |
| 3 | 000006 `pillar_occupation_link` | `occupation_id`, `pillar_kind` on pillars; `declared_seniority` on career paths |
| 4 | Import script (Go) | Loads selected O\*NET occupations, elements, requirements, alternate titles; records source version |
| 5 | Crosswalk seed | Manual mapping of the ~40 catalog technologies + skills to O\*NET elements, with confidence and note |
| 6 | 000007 `evidence_and_match` | `user_evidence`, `occupation_match`, `profile_composition`, `suggest_seniority` |
| 7 | Gate | Run on the author's real profile (entered manually through the app, never seeded) and review |

First O\*NET slice: Web Developers (15-1254), Web and Digital Interface Designers (15-1255), Software Developers (15-1252), Graphic Designers, plus at most one more. ESCO and CUOC wait until the gate passes.

Tests to add (pure SQL in `database/tests`, same style as `test_query_fixes.sql`):

| Test file | Proves |
| --- | --- |
| `test_taxonomy_constraints.sql` | Importance in 0–1; mapping targets exactly one catalog item; codes unique per source; provenance values valid |
| `test_evidence.sql` | Overlapping periods count once; unrated mastery uses the neutral value; each audience sees only its evidence |
| `test_match.sql` | Tiny fixture (2 occupations, 4 elements): coverage equals a hand-computed value; composition + other = 100%; `uses_suggested_data` set correctly |

## 10. Known issues

| # | Issue | Status |
| --- | --- | --- |
| 1 | Pillar radar averaged unrelated technologies | Fixed (commit b7f6c89) |
| 2 | NULL mastery silently dropped | Fixed: neutral 3 + `unrated_evidence_count` |
| 3 | Same project count for every technology | Fixed |
| 4 | Scoring reads projects only | Open: solved by `user_evidence` (step 6) |
| 5 | Handover doc listed missing files | Fixed: marked `(planned)` |
| 6 | Rollups walked below private nodes | Fixed, extended to all three audiences (commit 138cd32) |
| 7 | Pillars, career paths and parent projects could link across users | Fixed: composite `(id, user_id)` foreign keys (migration 000003) |
| 8 | `share_token` was not unique | Fixed: unique constraint (000003) |
| 9 | `experiences`, `educations`, `certifications`, `languages` had no visibility, so evidence from them could not respect audiences | Fixed: `visibility_level`, default `private` (000003); unblocks issue 4 |
| 10 | Trigger functions depended on the caller's `search_path` | Fixed: pinned to `career, pg_temp` (000003) |
| 11 | A share token from any of the user's paths opened all their unlisted content | Fixed: the token resolves to one path (public/unlisted, active user) and the summary card shows only that path; shared without a path returns nothing (recipe 5, `fix/share-token-scope`). Other queries need the same scope when they get endpoints |
| 12 | `users.is_active` was not checked; inactive profiles were still served | Fixed: hidden from public and shared audiences, visible to the owner (`fix/share-token-scope`) |
