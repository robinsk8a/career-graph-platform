# 🏛️ Professional Graph Platform: Database Architecture & Schema Specification (v1.0)

> **Database Engine:** PostgreSQL (v13+ / v18 Target)  
> **Schema:** `career`  
> **Script Reference:** [`database/migrations/000001_init_schema.up.sql`](../database/migrations/000001_init_schema.up.sql)  
> **Design Philosophy:** *Thick Database* (Enforcing business integrity, anti-corruption shields, and high-performance graph queries natively in SQL).

---

## 📌 1. Architectural Overview

The **Career Graph Platform** database models professional identities as an **evidence-based acyclic graph**. Information flows from the bottom up:
1. **Master Catalogs** (`technologies`, `skills`) provide normalized vocabulary.
2. **Evidence Nodes** (`projects`, `experiences`, `educations`, `certifications`) record real-world applications with granular weights.
3. **Compound Hierarchies** (`parent_id`) allow projects to nest into modular systems (e.g. Database $\rightarrow$ API $\rightarrow$ Frontend $\rightarrow$ Full Platform).
4. **Multi-Profile Apex** (`career_paths`) aggregates and projects specialized portfolio personas tailored to specific career roles.

---

## 🗺️ 2. Entity-Relationship Diagram (ERD)

```mermaid
erDiagram
    users ||--o{ career_paths : "defines"
    users ||--o{ projects : "owns"
    users ||--o{ experiences : "has"
    users ||--o{ educations : "attained"
    users ||--o{ certifications : "holds"
    users ||--o{ publications : "authored"
    users ||--o{ languages : "speaks"

    projects ||--o{ projects : "contains (hierarchy)"

    career_paths ||--o{ career_paths_technologies : "prioritizes"
    career_paths ||--o{ career_paths_skills : "prioritizes"
    career_paths ||--o{ career_paths_projects : "pins"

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
    technologies ||--o{ career_paths_technologies : "referenced"

    skills ||--o{ projects_skills : "referenced"
    skills ||--o{ experiences_skills : "referenced"
    skills ||--o{ educations_skills : "referenced"
    skills ||--o{ certifications_skills : "referenced"
    skills ||--o{ career_paths_skills : "referenced"
```

---

## ⚙️ 3. Core Architectural Pillars

### 1. Custom Domains (Strict Type Safety)
* **`email_type`**: Enforces valid email regex, forces lowercase trimmed normalization, and restricts length to `< 255`.
* **`url_type`**: Enforces strict `http://` or `https://` protocol prefixes.
* **`slug_type`**: Strict slug regex `^[a-z0-9]+(?:-[a-z0-9]+)*$` preventing empty values, leading/trailing hyphens, or double hyphens.
* **`valid_text_type`**: Prevents blank or whitespace-only inputs across all text columns.

### 2. Fractional Indexing for Drag & Drop UI (`DOUBLE PRECISION`)
* All sortable user profile collections (`projects`, `experiences`, `educations`, `certifications`, `languages`, `publications`, `career_paths`) utilize `sort_order DOUBLE PRECISION NOT NULL DEFAULT 0.0`.
* **Zero Write-Amplification**: When an item is moved between position `1.0` and `2.0`, the frontend sets `sort_order = 1.5`. Only a **single row** is updated, eliminating table locks.
* **Composite Feed Indexes**: Every profile entity has a composite B-Tree index on `(user_id, sort_order ASC)` to enable index-only sorted feed queries.

### 3. Hierarchical Compound Projects
* `parent_id UUID REFERENCES projects(id) ON DELETE CASCADE`: Supports infinite nesting of projects, sub-projects, microservices, and tasks.
* `project_type`: Enum classification (`'system'`, `'component'`, `'milestone'`).
* `display_mode`: Visibility rules (`'public_standalone'`, `'nested_only'`, `'archived'`).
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

### 5. Multi-Profile Apex (`career_paths`)
* Enables users to create specialized public personas (e.g. `/username/senior-backend-engineer` vs `/username/devops-architect`).
* **Single Primary Profile Shield**:
  ```sql
  CREATE UNIQUE INDEX unique_primary_career_path_per_user 
  ON career_paths (user_id) 
  WHERE is_primary = TRUE;
  ```

### 6. Reverse Foreign Key Indexes
* All 11 junction tables feature reverse B-Tree indexes on `technology_id` and `skill_id` to accelerate reverse lookups (*"Show all projects built with Go"*) and avoid full table locks during `CASCADE` deletions.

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
| Table | Hierarchy / Sorting | Business Shields & Integrity |
| :--- | :--- | :--- |
| `projects` | `parent_id`, `project_type`, `display_mode`, `sort_order` | `valid_dates`, `valid_current_status`, cycle trigger. |
| `experiences` | `sort_order` | `valid_dates`, `valid_current_status`. |
| `educations` | `sort_order` | `valid_dates`, `valid_current_status`. |
| `certifications` | `sort_order` | `valid_dates`, duplicate name/org unique index. |
| `publications` | `sort_order` | `valid_publication_type`. |
| `languages` | `sort_order` | `valid_proficiency`, duplicate language unique index. |
| `career_paths` | `sort_order`, `is_primary`, `is_public` | `unique_user_career_path_slug`, single primary index. |

### D. Graph Junction Tables (Many-to-Many)
| Junction Table | Connected Entities | Specialized Columns |
| :--- | :--- | :--- |
| `projects_technologies` | `projects` $\leftrightarrow$ `technologies` | `tech_relevance_weight` (1-10), `tech_mastery_level` (1-5), `tech_feature_rank` (1-5). |
| `projects_skills` | `projects` $\leftrightarrow$ `skills` | `skill_relevance_weight` (1-10), `skill_mastery_level` (1-5), `skill_feature_rank` (1-5). |
| `experiences_technologies` | `experiences` $\leftrightarrow$ `technologies` | `tech_relevance_weight` (1-10), `tech_mastery_level` (1-5). |
| `experiences_skills` | `experiences` $\leftrightarrow$ `skills` | `skill_relevance_weight` (1-10), `skill_mastery_level` (1-5). |
| `educations_technologies` | `educations` $\leftrightarrow$ `technologies` | `tech_relevance_weight` (1-10). |
| `educations_skills` | `educations` $\leftrightarrow$ `skills` | `skill_relevance_weight` (1-10). |
| `certifications_technologies` | `certifications` $\leftrightarrow$ `technologies` | `tech_relevance_weight` (1-10). |
| `certifications_skills` | `certifications` $\leftrightarrow$ `skills` | `skill_relevance_weight` (1-10). |
| `career_paths_technologies` | `career_paths` $\leftrightarrow$ `technologies` | `importance_weight` (1-10). |
| `career_paths_skills` | `career_paths` $\leftrightarrow$ `skills` | `importance_weight` (1-10). |
| `career_paths_projects` | `career_paths` $\leftrightarrow$ `projects` | `sort_order`, `is_pinned`. |

---

## 🍳 5. Key Query Recipes

### Recipe 1: Traverse Full Project Tree with Breadcrumbs (Recursive CTE)
```sql
WITH RECURSIVE project_tree AS (
    SELECT 
        id, user_id, parent_id, title, project_type, sort_order,
        1 AS depth, ARRAY[title] AS breadcrumbs
    FROM career.projects
    WHERE id = :root_project_id

    UNION ALL

    SELECT 
        c.id, c.user_id, c.parent_id, c.title, c.project_type, c.sort_order,
        pt.depth + 1, pt.breadcrumbs || c.title
    FROM career.projects c
    JOIN project_tree pt ON c.parent_id = pt.id
)
SELECT * FROM project_tree ORDER BY depth ASC, sort_order ASC;
```

### Recipe 2: Roll Up Technologies from Sub-Projects to Parent System
```sql
WITH RECURSIVE project_nodes AS (
    SELECT id FROM career.projects WHERE id = :root_project_id
    UNION ALL
    SELECT p.id FROM career.projects p
    JOIN project_nodes pn ON p.parent_id = pn.id
)
SELECT 
    t.id, t.name, t.category,
    ROUND(AVG(pt.tech_relevance_weight), 1) AS avg_weight,
    MAX(pt.tech_mastery_level) AS max_mastery,
    COUNT(DISTINCT pn.id) AS subprojects_count
FROM project_nodes pn
JOIN career.projects_technologies pt ON pt.project_id = pn.id
JOIN career.technologies t ON pt.technology_id = t.id
GROUP BY t.id, t.name, t.category
ORDER BY avg_weight DESC;
```

### Recipe 3: Calculate Candidate Score for a Career Path
```sql
SELECT 
    p.user_id,
    t.name AS tech_name,
    SUM(pt.tech_relevance_weight * CASE 
        WHEN p.sort_order = 1.0 THEN 2.0 
        ELSE 1.0 
    END) AS calculated_score
FROM career.projects p
JOIN career.projects_technologies pt ON pt.project_id = p.id
JOIN career.technologies t ON pt.technology_id = t.id
WHERE p.user_id = :user_id
GROUP BY p.user_id, t.name
ORDER BY calculated_score DESC;
```
