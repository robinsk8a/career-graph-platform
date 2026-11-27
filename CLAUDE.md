# CLAUDE.md: Graph Career (career-graph-platform)

Read this first in every session. It records what the project is, how Robinson wants to work, the rules already decided, what is done, and what comes next.

## Status: paused at a foundation MVP (2026-11-27)

Robinson paused the project to work on simpler projects and build technical knowledge; he will come back to it. **The VPS deploy is postponed**, not cancelled.

**What works today** (all tested): the database with visibility model B and integrity checks; the Go API's profile summary card with share links scoped to one path; the SvelteKit page `/p/{username}` (server-rendered public card, `#s=<token>` upgrade to the shared view); the full Docker stack behind Caddy. Start it with `make stack-up` (then `make db-up` and `make db-seed` on a new database) and check it with `make smoke`; the site is on `http://localhost:8000`.

**What it is not yet:** a matching system. Nothing is compared with official occupations until phase 2–3. Call it a foundation MVP, not the match system, in articles or a portfolio.

**When resuming:**
1. **Check before building.** Dependencies will have moved (SvelteKit 3 especially). Run `make db-reset`, `make api-test` (with `DATABASE_URL`), `make web-test`, `make web-check`, `make stack-up` + `make smoke`, and fix what broke before new work.
2. **Deploy** (phase 1 step 3 below), if still wanted.
3. **Phase 2** (official reference data).
4. **Data entry through the app: missing from the original plan and needed by the phase 3 gate.** The gate says Robinson enters his real profile through the app, but today the app only reads one card. Needs authentication (open question; recommended: email + argon2id password, sessions in Postgres, HttpOnly cookies, invite-only sign-up), write endpoints (projects with technology/skill evidence, pillars, career paths, experiences, educations, certifications, visibility), and simple editing screens. Probably the largest remaining piece.
5. **Phase 3** (match engine) and the gate. Design the vacancy model (next item) before building it.
6. **Vacancies and validation: not designed yet, needed by the thesis.** The thesis covers "any profile or vacancy" and the validation set compares vacancies against a title-based baseline, but the spec has no vacancy model and no profile↔vacancy comparison. Recommended v1 = profile side (items 1–5); this item is the version that proves the thesis.

Not needed for v1: recruiter search, community layer, ESCO/CUOC, sqlc, visual polish.

## Why this project exists

Job titles no longer work as a shared language: the same title hides different roles, and different titles hide the same role. Recruiters often cannot say what they need, and hybrid professionals cannot tell where they fit. Robinson's own case: "Design Engineer" returns both web product roles and CAD/mechanical roles, and almost no LinkedIn listings use the name.

**Thesis:** describe any profile or vacancy as a weighted combination of **officially defined occupations** (O\*NET first, then ESCO and CUOC), measured against real evidence (projects, experience, education, certifications), instead of matching job titles. The project is run like a degree project: a reference implementation plus an article series, one article per phase, finished whether or not it gains users.

Full design: [`docs/MATCH_SYSTEM_SPEC.md`](docs/MATCH_SYSTEM_SPEC.md). Database details: [`docs/DATABASE_ARCHITECTURE.md`](docs/DATABASE_ARCHITECTURE.md).

## How to work with Robinson

- **He is the creator; you are the assistant.** Propose, explain trade-offs, then implement what he chooses.
- **One thing at a time, done well.** Small vertical slices that run end to end; no parallel half-finished work.
- **Approval before changes land.** Show the plan, then the diff. Never commit or push without his explicit OK. One branch per feature.
- **Guardian stance (he asked for it).** He is highly experimental. Flag objectively, every time it applies, when an idea or approach (his or yours) could be wrong or work against his goals, and say why. Do not just agree.
- **Test first.** Write the failing test, then the fix. Report exactly what was run and on which versions.
- He writes in Spanish or English; answer in the language he uses.

## Stack and layout

| Area | Tech | Path |
| --- | --- | --- |
| Database | PostgreSQL 18, golang-migrate, pure-SQL tests | `database/` |
| API | Go 1.24+, chi, pgx v5 (hand-written queries for now) | `apps/api/` |
| Web | SvelteKit 3, TypeScript, adapter-node, Vitest | `apps/web/` |
| Infra | Docker Compose (Postgres, pgAdmin, migrate; profile `app`: API, web, Caddy) | `docker-compose.yml`, `deploy/Caddyfile`, `apps/*/Dockerfile` |

`PROJECT_STATE_AND_HANDOVER.md` has the full monorepo map; items marked `(planned)` do not exist yet.

## Commands

```bash
make docker-up          # Postgres 18 + pgAdmin
make db-up              # apply migrations
make db-seed            # catalog + demo profiles (alex_morgan, sarah_chen)
make db-test            # 4 pure-SQL suites: constraints, queries, query fixes, integrity
make db-reset           # down -> up -> seed -> test
make db-new name=x      # new numbered migration pair
make db-schema-dump     # regenerate database/schema.sql (generated, never edit)
make api-run            # Go API on :8080 (reads DATABASE_URL from .env)
make api-test           # Go unit + integration tests (integration needs DATABASE_URL)
```

## Rules already decided (do not re-open without Robinson)

**Data and method**
- **Official data first.** Source tiers: `official` > `institutional` > `suggested`. Suggested values come only from documented research when nothing else exists, are always labeled, store a reference, and are replaced when better data appears. Thesis validation uses official + institutional only.
- **Deterministic core.** Matching is computed by documented SQL rules; a language model may only read free text or write explanations, never decide.
- **Parameters are data** in a versioned `career.scoring_params` table; every result records its `params_version`.
- **Coverage ≠ composition.** Coverage per occupation (independent percentages) and composition of the profile (sums to 100%) are always shown and labeled separately, with the source and "N of M requirements".
- Seniority levels: Entry → Junior → Mid → Senior → Lead. The engine only suggests; the user's declared level is final; recruiter views show both.
- Community suggestions are a separate, labeled layer: proportions not raw counts, evidence-backed only, built last.

**Privacy (visibility model B, implemented)**
- Audiences: `owner` (everything), `shared` (valid share token: public + unlisted), `public` (public only). Unknown values fail closed to public.
- Every query takes the audience. **The server decides the audience, never the caller.**
- A hidden node cuts off its whole branch in recursive queries.
- New items default to `private` (migration 000002).
- `share_token` goes to the owner only; the API reads it from the `X-Share-Token` header, never the URL, and logs only paths.
- **A share link opens only its own career path.** The server resolves the token to one path (public/unlisted, active user; recipe 5) and the `shared` audience always carries that path ID; without one, a shared query returns nothing (no fallback to the primary path). Any query that gets a `shared` endpoint later (pillar scores, radar, project tree, rollups) must take the path scope too: today only the summary card is scoped.
- Inactive users (`is_active = false`) are visible to their owner only.
- Still to build: recruiter search is opt-in; community statistics need at least 10 opted-in people.

**Code**
- Never edit an applied migration; add a new one. `database/schema.sql` is generated.
- Linking tables between user-owned items (`pillars_projects`, `master_paths_pillars`) carry `user_id`; inserts must pass it, and composite FKs reject cross-user links (000003).
- Query text exists in three places today: `database/queries/*.sql`, the mirrors in `database/tests/test_query_fixes.sql`, and `apps/api/internal/repository`. Change all of them together; the tests catch drift. sqlc can remove the Go copy later.
- **Robinson's real data never goes in seeds.** He enters it manually through the app as a tester.
- Demo seeds set `visibility_level` explicitly (default is private).

## Done so far

| Commit | What |
| --- | --- |
| b7f6c89 | Scoring fixes: per-item project counts, unrated mastery = neutral 3 + `unrated_evidence_count`, pillar-only radar; privacy cut-off in tree queries; `test_query_fixes.sql`; docs |
| 138cd32 | Visibility model B: migration 000002 (private by default), `:audience` on all queries, `share_token` owner-only, demo seed visibility explicit, 14 SQL tests |
| 4b0d244 | `apps/api`: `GET /healthz`, `GET /v1/profiles/{username}` (summary card), server-side audience, 15 Go tests, `make api-run` / `api-test`, `API_PORT` in `.env.example` |
| 0684ada | Migration 000003 `integrity`: composite `(id, user_id)` FKs (pillar pins, path compositions, parent projects), unique `share_token`, `visibility_level` (default private) on experiences/educations/certifications/languages, pinned `search_path` on trigger functions; `test_integrity.sql` (8 tests, exact SQLSTATEs); seeds and fixtures pass `user_id`; constraint test 12 now catches `check_violation` only |
| 2bbfbb9 | Share link scope: token resolves to one path (recipe 5: public/unlisted, active user); summary card takes a path ID, `shared` without one returns nothing; inactive users hidden outside owner; `model.Viewer`, `ResolveShareToken` replaces `ShareTokenMatches`; SQL tests 15–18, 3 new Go integration tests |
| f014861 | `apps/web` (SvelteKit 3): `/p/{username}` renders the public card on the server (real 404s); a `#s=<token>` fragment upgrades it in the browser to the shared view, also from the 404 page (unlisted primary paths); same-origin `/v1` (Vite proxy in dev, `handleFetch` rewrite to `API_URL` on the server); 39 Vitest tests; `make web-*`; stale query copy removed from `DATABASE_ARCHITECTURE.md` |
| (pending commit, `feat/docker`) | Dockerfiles (API: distroless nonroot + `healthcheck` subcommand; web: node alpine, `build/` only, user `node`), `deploy/Caddyfile` (`/v1/*` -> api, rest -> web, security headers, no access log), compose profile `app` (only Caddy publishes a port), `scripts/smoke.sh` (6 checks), `make stack-*` / `smoke` |

Verified on Robinson's Mac (2026-11-24): `make db-reset` on PostgreSQL 18.6 (32/32 SQL tests), `make api-test` on Go 1.27.4 with the `.env` `DATABASE_URL` (15/15, integration tests not skipped), and a live `make api-run` smoke test. `scripts/db.sh` had lost its executable bit in b7f6c89 (every `make db-*` failed); restored on `feat/api-skeleton`.

Verified 2026-11-27 on `fix/integrity-migration`: `make db-reset` on PostgreSQL 18.6 (40/40 SQL tests), single-step down/up of 000003 on seeded data (backfill kept all 7 pins and 7 compositions), Go 1.27.4 `go vet` + 15/15 tests.

Verified 2026-11-27 on `fix/share-token-scope`: `make db-reset` on PostgreSQL 18.6 (44/44 SQL tests), Go 1.27.4 `go vet` + 18/18 tests (integration not skipped), recipes 4–5 run from the query file in psql, and a live API smoke test on the demo seeds (no token → primary path, public; path B token → path B, shared; random token or another user's token → public).

## Next steps, in order

### 0. Close the open work
Done 2026-11-24/27: API work committed, PRs opened and merged into `main`.

### 0.5 Integrity and share scope (approved 2026-11-27)
1. ~~Slice 1, `fix/integrity-migration`: migration 000003~~ (spec known issues 7–10). Merged (0684ada).
2. ~~Slice 2, `fix/share-token-scope`~~ (spec known issues 11–12): share link opens only its own path; inactive users hidden. Merged (2bbfbb9).

### Phase 1: first vertical slice (finish)
1. ~~**Web, first view**~~ (`apps/web`): profile card at `/p/{username}`, share links as `/p/{username}#s=<token>` (the fragment never reaches a server or log; the page sends the token in `X-Share-Token`). Merged (f014861). Known trade-offs: share-link visitors briefly see the public card before the shared one; the token stays in the address bar so a refresh keeps working.
2. ~~**Docker**~~: images for API and web, Caddy as the single entry point, compose profile `app`, `scripts/smoke.sh`. Pending commit.
3. **Deploy to the VPS** (shared with two friends): production override (domain in `SITE_ADDRESS` for automatic TLS, no published Postgres/pgAdmin ports, real secrets), **a least-privilege database role for the API** (today it connects as the `postgres` superuser; `SELECT` on `career` is enough for now), migrations + demo seeds only, backups, `make smoke url=https://<domain>`. Ask first: free ports/domains on the shared VPS, any existing reverse proxy, where backups go. Phase 1 ends with this running publicly.
4. **Article 1, "Why job titles fail"** (Robinson writes; draw on the thesis problem statement).

### Phase 2: official reference (spec section 9, steps 1–5)
Migrations 000004–000006, the Go import script for the first O\*NET slice, the manual crosswalk seed, and their tests.

### Phase 3: match engine + gate (spec step 6–7)
Migration 000007 (`user_evidence`, `occupation_match`, `profile_composition`, `suggest_seniority`), which also fixes known issue 4 (evidence from all sources). **Gate:** Robinson enters his real profile manually; the engine must describe it accurately before phase 4 starts.

### Later
Authentication (needed for the `owner` audience), more endpoints (pillar scores, radar, project tree, all audience-aware), opt-in recruiter search, language layer for recruiter text, validation set of 50–100 hand-labeled vacancies against a title-based baseline, community layer, ESCO + CUOC, possible move to sqlc.

## Open questions (ask Robinson; do not decide alone)

- Seniority thresholds (what moves someone between levels): propose in phase 3.
- Authentication approach: not discussed yet; needed before `owner` exists.
- Lightcast commercial license terms, if it is ever used.
- When to switch the query layer to sqlc.

## Environment notes

- **SvelteKit 3 differs from Kit 2 docs and examples:** config goes in `sveltekit({...})` inside `vite.config.ts` (no `svelte.config.js`); `$lib` is now `#lib` (a `package.json` subpath import) and TS imports carry the extension (`#lib/api.ts`); env vars are declared in `src/env.ts` with `defineEnvVars` and read from `$app/env/private` / `$app/env/public`; `HandleFetch` and friends come from `@sveltejs/kit/hooks`; `tsconfig.json` extends `$app/tsconfig`. Verified against the installed types, not memory.

- Go ≥ 1.24 and pgx v5.8.0 were chosen so the sandbox could build and test them. pgx v5.13 needs Go 1.25; upgrade with `go get github.com/jackc/pgx/v5@latest` when wanted.
- Robinson also keeps the thesis and the earlier spec as Claude docs (not reachable from here). This repo is the source of truth for code decisions.
