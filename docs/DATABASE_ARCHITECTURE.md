# 🏛️ Professional Graph Platform: Database Architecture & Schema Specification (v1.1)

> **Database Engine:** PostgreSQL (v13+ / v18 Target)  
> **Schema:** `career`  
> **Script Reference:** [`database/migrations/000001_init_schema.up.sql`](../database/migrations/000001_init_schema.up.sql)  
> **Design Philosophy:** *Thick Database* (Enforcing business integrity, anti-corruption shields, privacy governance, and high-performance graph queries natively in SQL).

---

## 📌 1. Architectural Overview

The **Career Graph Platform** database models professional identities as an **evidence-based acyclic graph** with a **composable 3-tier career architecture**:
1. **Master Catalogs** (`technologies`, `skills`) provide normalized vocabulary.
2. **Evidence Nodes** (`projects`, `experiences`, `educations`, `certifications`, `publications`, `languages`) record real-world applications with granular weights. Every evidence node supports enterprise privacy (`visibility_level`).
3. **Compound Hierarchies** (`parent_id`) allow projects to nest into modular systems (e.g. Database $\rightarrow$ API $\rightarrow$ Frontend $\rightarrow$ Full Platform).
4. **Professional Pillars (`professional_pillars`)**: Modular competency building blocks representing focused domains of strength (e.g., *Backend Systems*, *Design Engineering*, *Cloud Automation*). Enables instant Day-1 onboarding.
5. **Composable Apex Profiles (`master_career_paths`)**: Flexible containers allowing candidates to compose multiple pillars into hybrid job personas (e.g., *Hybrid Systems & Product Engineer*), complete with emphasis weights and private recruiter share tokens.

---

## 🗺️ 2. Entity-Relationship Diagram (ERD)

```mermaid
erDiagram
    users ||--o{ master_career_paths : "defines"
    users ||--o{ professional_pillars : "owns"
    users ||--o{ projects : "owns"
    users ||--o{ experiences : "has"
    users ||--o{ educations : "attained"
    users ||--o{ certifications : "holds"
    users ||--o{ publications : "authored"
    users ||--o{ languages : "speaks"

    master_career_paths ||--o{ master_paths_pillars : "composes"
    professional_pillars ||--o{ master_paths_pillars : "composed by"

    projects ||--o{ projects : "contains (hierarchy)"

    professional_pillars ||--o{ pillars_technologies : "prioritizes"
    professional_pillars ||--o{ pillars_skills : "prioritizes"
    professional_pillars ||--o{ pillars_projects : "highlights"

    projects ||--o{ projects_technologies : "uses"
    projects ||--o{ projects_skills : "demonstrates"

    experiences ||--o{ experiences_technologies : "applied"
    experiences ||--o{ experiences_skills : "developed"

    educations ||--o{ educations_technologies : "taught"
    educations ||--o{ educations_skills : "acquired"

    certifications ||--o{ certifications_technologies : "validates"
    certifications ||--o{ certifications_skills : "certifies"

    technologies ||--o{ projects_technologies : "referenced"
    technologies ||--o{ experiences_technologies : "referenced"
    technologies ||--o{ educations_technologies : "referenced"
    technologies ||--o{ certifications_technologies : "referenced"
    technologies ||--o{ pillars_technologies : "referenced"

    skills ||--o{ projects_skills : "referenced"
    skills ||--o{ experiences_skills : "referenced"
    skills ||--o{ educations_skills : "referenced"
    skills ||--o{ certifications_skills : "referenced"
    skills ||--o{ pillars_skills : "referenced"
```

---

## ⚙️ 3. Core Architectural Pillars

### 1. Custom Domains (Strict Type Safety & Privacy Governance)
* **`email_type`**: Enforces valid email regex, forces lowercase trimmed normalization, and restricts length to `< 255`.
* **`url_type`**: Enforces strict `http://` or `https://` protocol prefixes.
* **`slug_type`**: Strict slug regex `^[a-z0-9]+(?:-[a-z0-9]+)*$` preventing empty values, leading/trailing hyphens, or double hyphens.
* **`valid_text_type`**: Prevents blank or whitespace-only inputs across all text columns.
* **`visibility_type`**: Strict validation (`'public'`, `'unlisted'`, `'private'`) protecting proprietary work and enterprise NDAs.

### 2. Fractional Indexing for Drag & Drop UI (`DOUBLE PRECISION`)
* All sortable user profile collections (`projects`, `experiences`, `educations`, `certifications`, `languages`, `publications`, `professional_pillars`, `master_career_paths`, `master_paths_pillars`) utilize `sort_order DOUBLE PRECISION NOT NULL DEFAULT 0.0`.
* **Zero Write-Amplification**: When an item is moved between position `1.0` and `2.0`, the frontend sets `sort_order = 1.5`. Only a **single row** is updated, eliminating table locks.
* **Composite Feed Indexes**: Every profile entity has a composite B-Tree index on `(user_id, sort_order ASC)` to enable index-only sorted feed queries.

### 3. Hierarchical Compound Projects
* `parent_id UUID REFERENCES projects(id) ON DELETE CASCADE`: Supports infinite nesting of projects, sub-projects, microservices, and tasks.
* `project_type`: Enum classification (`'system'`, `'component'`, `'milestone'`).
* `display_mode`: Visibility rules (`'public_standalone'`, `'nested_only'`, `'archived'`).
* `visibility_level`: Privacy tier (`'public'`, `'unlisted'`, `'private'`).
* **Cycle Prevention**: The `prevent_project_hierarchy_cycle()` PL/pgSQL trigger mathematically blocks circular references and enforces a maximum depth limit.

### 4. Contextual Top-N Ranking (Partial Unique Indexes)
* Technologies and skills in projects have a `tech_feature_rank INT CHECK (BETWEEN 1 AND 5)`.
* **Partial Unique Index**:
  ```sql
  CREATE UNIQUE INDEX unique_tech_rank_per_project 
  ON projects_technologies (project_id, tech_feature_rank) 
  WHERE tech_feature_rank IS NOT NULL;
  ```
  Enforces at most one item per rank (1 to 5) while allowing unlimited standard unranked (`NULL`) technologies without trigger overhead.

### 5. Composable Multi-Pillar Apex (`master_career_paths`)
* Enables users to project specialized public personas (e.g. `/username/hybrid-systems-product-engineer`).
* **Single Primary Profile Shield**:
  ```sql
  CREATE UNIQUE INDEX unique_primary_master_career_path_per_user 
  ON master_career_paths (user_id) 
  WHERE is_primary = TRUE;
  ```
* **Recruiter Share Tokens**: Every master career path generates a unique `share_token UUID` allowing candidates to grant private, unlisted access to specific recruiters without making confidential work globally indexable.

### 6. Reverse Foreign Key Indexes
* All 12 junction tables feature reverse B-Tree indexes on foreign keys to accelerate reverse lookups and avoid full table locks during `CASCADE` deletions.

---

## 📋 4. Data Dictionary

### A. Master Catalogs
| Table | Key Columns | Description |
| :--- | :--- | :--- |
| `technologies` | `id`, `name`, `slug`, `category`, `icon_url`, `official_docs_url` | Global catalog for languages, frameworks, DBs, tools. |
| `skills` | `id`, `name`, `slug`, `category`, `description` | Global catalog for soft skills, methodologies, design. |

### B. User Management & Authentication
| Table | Key Columns | Description |
| :--- | :--- | :--- |
| `users` | `id`, `username`, `email`, `social_links` (JSONB), `password_hash`, `auth_provider`, `provider_id` | Core user table with hybrid local/OAuth authentication constraint. |

### C. Evidence & Profile Nodes (One-to-Many with `users`)
| Table | Hierarchy / Sorting | Privacy & Integrity Shields |
| :--- | :--- | :--- |
| `projects` | `parent_id`, `project_type`, `display_mode`, `sort_order` | `visibility_level`, `valid_dates`, `valid_current_status`, cycle trigger, parent must belong to the same user (`(parent_id, user_id)` FK, 000003). |
| `experiences` | `sort_order` | `visibility_level` (000003), `valid_dates`, `valid_current_status`. |
| `educations` | `sort_order` | `visibility_level` (000003), `valid_dates`, `valid_current_status`. |
| `certifications` | `sort_order` | `visibility_level` (000003), `valid_dates`, duplicate name/org unique index. |
| `publications` | `sort_order` | `visibility_level`, `valid_publication_type`. |
| `languages` | `sort_order` | `visibility_level` (000003), `valid_proficiency`, duplicate language unique index. |
| `professional_pillars` | `sort_order` | `visibility_level`, `unique_user_pillar_slug`. |
| `master_career_paths` | `sort_order`, `is_primary` | `visibility_level`, `share_token` (unique, 000003), `unique_user_master_career_path_slug`, single primary index. |

### D. Graph Junction Tables (Many-to-Many)
| Junction Table | Connected Entities | Specialized Columns |
| :--- | :--- | :--- |
| `master_paths_pillars` | `master_career_paths` $\leftrightarrow$ `professional_pillars` | `user_id` (both sides must belong to it, 000003), `emphasis_weight` (1-10), `sort_order`. |
| `pillars_technologies` | `professional_pillars` $\leftrightarrow$ `technologies` | `importance_weight` (1-10). |
| `pillars_skills` | `professional_pillars` $\leftrightarrow$ `skills` | `importance_weight` (1-10). |
| `pillars_projects` | `professional_pillars` $\leftrightarrow$ `projects` | `user_id` (both sides must belong to it, 000003), `relevance_weight` (1-10), `sort_order`, `is_pinned`. |
| `projects_technologies` | `projects` $\leftrightarrow$ `technologies` | `tech_relevance_weight` (1-10), `tech_mastery_level` (1-5), `tech_feature_rank` (1-5). |
| `projects_skills` | `projects` $\leftrightarrow$ `skills` | `skill_relevance_weight` (1-10), `skill_mastery_level` (1-5), `skill_feature_rank` (1-5). |
| `experiences_technologies` | `experiences` $\leftrightarrow$ `technologies` | `tech_relevance_weight` (1-10), `tech_mastery_level` (1-5). |
| `experiences_skills` | `experiences` $\leftrightarrow$ `skills` | `skill_relevance_weight` (1-10), `skill_mastery_level` (1-5). |
| `educations_technologies` | `educations` $\leftrightarrow$ `technologies` | `tech_relevance_weight` (1-10). |
| `educations_skills` | `educations` $\leftrightarrow$ `skills` | `skill_relevance_weight` (1-10). |
| `certifications_technologies` | `certifications` $\leftrightarrow$ `technologies` | `tech_relevance_weight` (1-10). |
| `certifications_skills` | `certifications` $\leftrightarrow$ `skills` | `skill_relevance_weight` (1-10). |

---

## 🍳 5. Key Query Recipes

### Recipe 1: Recruiter 6-Second Executive Scan
```sql
SELECT 
    u.id AS user_id,
    u.full_name,
    u.username,
    u.avatar_url,
    mcp.title AS hybrid_job_title,
    mcp.headline,
    mcp.share_token,
    (
        SELECT jsonb_agg(
            jsonb_build_object(
                'pillar_id', pp2.id,
                'title', pp2.title,
                'emphasis', mpp2.emphasis_weight,
                'sort_order', mpp2.sort_order
            ) ORDER BY mpp2.sort_order ASC
        )
        FROM career.master_paths_pillars mpp2
        JOIN career.professional_pillars pp2 ON mpp2.pillar_id = pp2.id
        WHERE mpp2.master_career_path_id = mcp.id
    ) AS pillars_summary
FROM career.users u
JOIN career.master_career_paths mcp ON mcp.user_id = u.id AND mcp.is_primary = TRUE
WHERE u.username = :username;
```

### Recipe 2: Composable Master Career Path Competency Radar
Source: [`database/queries/career_path_scoring.sql`](../database/queries/career_path_scoring.sql) (recipe 3).

Each pillar is scored on its **own** technologies only (`pillars_technologies`): the best evidence per technology on the pillar's non-private projects, averaged with the pillar's `importance_weight`, where technologies with no evidence count as 0. The result (0–50) is then weighted by the path's `emphasis_weight`.

### Recipe 3: Traverse Project Tree with Breadcrumbs & Privacy Shield
Source: [`database/queries/project_tree.sql`](../database/queries/project_tree.sql); bottom-up rollups in [`database/queries/tech_skill_rollups.sql`](../database/queries/tech_skill_rollups.sql).

Both take `:audience` (see below). The recursion **stops at any node the audience cannot see**, so a hidden node cuts off its whole branch: its title never reaches a breadcrumb, and visible sub-projects nested under it never surface.

### Scoring & privacy conventions
These rules are shared by every scoring query and covered by [`database/tests/test_query_fixes.sql`](../database/tests/test_query_fixes.sql):

* **Evidence** of one item on one project = relevance weight (1–10) × mastery (1–5), so 1–50.
* **Unrated mastery** (`NULL`) counts as the neutral value 3 and is reported (`unrated_evidence_count`) instead of silently dropping out.
* **Project counts** only include projects that actually carry the item.
* **Audience** (`:audience`) decides what every query can see:

| Audience | Who | Sees |
| --- | --- | --- |
| `owner` | The user, on their own dashboard | Everything |
| `shared` | Someone opening the owner's share link | `public` + `unlisted`, inside the one career path the link opens |
| `public` | Public pages and recruiter search | `public` only |

  Any other value behaves like `public`, so a typo fails closed. The `share_token` (the key to unlisted content) is only returned to the owner. A token resolves to its own path only (recipe 5: public or unlisted path, active user), and a `shared` query without that path returns nothing. Inactive users are visible to their owner only.
* **Private by default:** since migration 000002, new projects, publications, pillars and career paths start as `private` until the user shares them.

The query files are the single source of truth; this document describes them rather than copying them, so the two cannot drift apart.
