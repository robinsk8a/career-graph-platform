# 🚀 Professional Graph & Portfolio Platform: State & Handover Context

> **Version:** 1.1.0-alpha  
> **Date:** September 2026  
> **Target Stack:** PostgreSQL 18, Go (Backend API), SvelteKit / TypeScript (Frontend), Docker  
> **Purpose:** Comprehensive handover document capturing current architectural decisions, deliverables, database state, and the robust monorepo structure to seamlessly continue development in a new repository.

---

## 🧭 1. Executive Summary & Product Vision

This project is a **Professional Graph API & Multi-Profile Portfolio Platform** designed to replace flat, static developer resumes with an **evidence-based, bottom-up technical knowledge graph**.

### Core Value Propositions:
1. **Bottom-Up Evidence Flow**: Mastery is not claimed; it is demonstrated. Projects, work history, education, and certifications attach to a master catalog of technologies and skills with **usage weights (1–10)** and **mastery levels (1–5)**.
2. **Compound Narrative Hierarchies**: Projects can nest into sub-projects and phases (e.g. *Portfolio Platform* $\rightarrow$ *Phase 1: PostgreSQL Schema* $\rightarrow$ *Phase 2: Go Backend API* $\rightarrow$ *Phase 3: SvelteKit UI*), telling the complete engineering story while allowing sub-projects to exist as standalone showcases.
3. **Modular Building Blocks (`professional_pillars`)**: Represents distinct competency domains (e.g., *Backend & Distributed Systems*, *Cloud Infrastructure & Automation*, *UI/UX Design Systems*). Provides low day-1 onboarding friction.
4. **Composable Career Apex (`master_career_paths`)**: Users can compose multiple pillars into hybrid job personas (e.g., *Hybrid Systems & Product Engineer*), complete with emphasis weights (1–10) and single-primary profile constraints.
5. **Privacy by Design**: Granular `visibility_level` (`public`, `unlisted`, `private`) protecting enterprise NDAs and proprietary architectures while generating `share_token` URLs for targeted recruiter access.
6. **Reactive Drag & Drop UX**: Implemented via **Fractional Indexing (`sort_order DOUBLE PRECISION`)**, enabling single-row midpoint updates without locking or shifting rows.

---

## 📂 2. Monorepo Folder Structure

> Items marked `(planned)` do not exist in the repository yet; everything else does.

```text
career-graph-platform/
│
├── .github/                      # CI/CD Workflows (folder exists, workflows planned)
│   └── workflows/
│       ├── api-ci.yml            # (planned) Go tests, linter (golangci-lint), build
│       ├── web-ci.yml            # (planned) SvelteKit build, type-check, vitest
│       └── db-verify.yml         # (planned) Postgres migration validation
│
├── apps/                         # Independent Executables / Deployable Services
│   │
│   ├── api/                      # ⚡ Backend API (Go 1.24+): first slice built (healthz, profile summary)
│   │   ├── cmd/
│   │   │   └── server/
│   │   │       └── main.go       # Entrypoint (Chi router, pgx pool, graceful shutdown)
│   │   ├── internal/             # Private application code (Clean Architecture)
│   │   │   ├── handler/          # HTTP request controllers / REST endpoints
│   │   │   ├── service/          # Business logic & graph scoring algorithms
│   │   │   ├── repository/       # Database access layer (hand-written pgx for now; sqlc later)
│   │   │   └── model/            # Domain models and DTOs
│   │   ├── sqlc.yaml             # (planned) sqlc configuration file
│   │   ├── go.mod
│   │   ├── go.sum                # created by `go mod tidy` on first run
│   │   └── Dockerfile            # static binary on distroless (nonroot); `/server healthcheck` for the container check
│   │
│   └── web/                      # 🎨 Frontend (SvelteKit 3 / TypeScript / adapter-node)
│       ├── src/
│       │   ├── env.ts            # API_URL (server side only)
│       │   ├── hooks.server.ts   # server-side /v1 fetches go to API_URL
│       │   ├── lib/              # API client, share-token reader, ProfileCard, ProfileView (import as #lib/...)
│       │   │   ├── server/       # server-only: API rewrite, public profile load
│       │   │   ├── components/   # (planned) drag-and-drop cards, skill badges, timelines
│       │   │   └── graph/        # (planned) graph canvas rendering
│       │   └── routes/           # / and /p/[username] (public card + share-link upgrade); dashboard (planned)
│       ├── vite.config.ts        # SvelteKit config lives here in Kit 3 (no svelte.config.js); dev proxy /v1 -> API
│       ├── package.json
│       └── Dockerfile            # node:alpine runtime with only build/ + package.json, runs as `node`
│
├── database/                     # 🗄️ Database Management & Migrations
│   ├── migrations/               # Immutable versioned migration files
│   │   ├── 000001_init_schema.up.sql   # <- Core schema DDL (v1.1)
│   │   └── 000001_init_schema.down.sql # Clean revert script
│   ├── seeds/                    # Starter & test datasets
│   │   ├── 000001_catalog_seeds.sql    # Standard Techs & Skills catalog
│   │   └── 000002_demo_profile.sql     # Demo profiles with pillars & master paths
│   ├── queries/                  # Raw SQL queries compiled by sqlc into Go
│   │   ├── users.sql                    # (planned)
│   │   ├── projects.sql                 # (planned)
│   │   ├── career_path_scoring.sql      # Recruiter scan & competency radar queries
│   │   ├── project_tree.sql             # Recursive tree traversal with privacy cut-off
│   │   ├── tech_skill_rollups.sql       # Recursive tree rollups with privacy cut-off
│   │   └── catalog.sql                  # (planned)
│   ├── tests/                    # Pure-SQL test suites (constraints, queries, query fixes)
│   └── schema.sql                # GENERATED snapshot (make db-schema-dump), never edit by hand
│
├── docs/                         # Architecture Documentation & Diagrams
│   ├── DATABASE_ARCHITECTURE.md  # Schema specs, data dictionary, CTE query recipes
│   ├── USER_JOURNEY.md           # (planned) 6-Stage end-to-end user lifecycle
│   └── API_SPEC.md               # (planned) REST API endpoints & payload contracts
│
├── deploy/
│   └── Caddyfile                 # Reverse proxy: /v1/* -> api, rest -> web; TLS when SITE_ADDRESS is a domain
│
├── scripts/                      # Local environment & CI scripts
│   ├── db.sh                     # Migration, seed, and test runner
│   └── smoke.sh                  # Smoke test of the running stack through Caddy (local or VPS)
│
├── docker-compose.yml            # PostgreSQL 18, pgAdmin, migrate (profile tools); api, web, caddy (profile app)
├── Makefile                      # Universal project CLI task runner
├── .env.example                  # Template environment variables
├── .gitignore
└── README.md
```

---

## 🗄️ 3. Current Database Schema Summary

The database is built on the **Thick Database** pattern in PostgreSQL:

### Schema Breakdown:
* **Schema & Engine**: `career` schema on **PostgreSQL 18** (with `pgcrypto` extension).
* **Custom Domains**:
  * `email_type`: Format regex, lowercase normalization, `< 255` length.
  * `url_type`: Strict `http://` or `https://` prefix check.
  * `slug_type`: Strict regex `^[a-z0-9]+(?:-[a-z0-9]+)*$` (no double/trailing hyphens).
  * `valid_text_type`: Blocks empty strings or whitespace-only inputs.
  * `visibility_type`: Protects confidential work (`'public'`, `'unlisted'`, `'private'`).
* **Entities (9 Core Tables)**:
  1. `career.users`: Identity, hybrid auth constraint (`valid_auth_credentials`), and dynamic `social_links` JSONB.
  2. `career.technologies`: Master catalog for languages, frameworks, DBs, devops, and tools.
  3. `career.skills`: Master catalog for soft skills, methodologies, design, and tools.
  4. `career.projects`: Compound hierarchies (`parent_id`, `project_type`, `display_mode`), fractional `sort_order`, `visibility_level`, survey `custom_data` JSONB.
  5. `career.experiences`: Work history with start/end dates and current role shields.
  6. `career.educations`: Degrees and institutions with date shields.
  7. `career.certifications`: Licenses and credentials with duplicate prevention index.
  8. `career.professional_pillars`: Focused competency domains with `visibility_level`.
  9. `career.master_career_paths`: Composable hybrid apex with `unique_primary_master_career_path_per_user` partial index and `share_token`.
  10. `career.languages` & `career.publications`: Supplementary profile evidence with privacy levels.
* **Junction Tables (12 M:N Relationships)**:
  * `master_paths_pillars`: Composes pillars into master hybrid paths with `emphasis_weight` (1–10).
  * `pillars_technologies` & `pillars_skills`: Maps priority techs and skills to specific pillars.
  * `pillars_projects`: Pins and weights flagship project evidence for each pillar.
  * `projects_technologies` & `projects_skills`: Features `tech_feature_rank` (Top 5 partial index).
  * `experiences_technologies` & `experiences_skills`.
  * `educations_technologies` & `educations_skills`.
  * `certifications_technologies` & `certifications_skills`.
  * *All 12 junction tables feature reverse B-Tree indexes on foreign keys to prevent lock contention on CASCADE.*
* **Automated Functions & Triggers**:
  * `update_updated_at_column()`: Automatically sets `NEW.updated_at = CURRENT_TIMESTAMP`.
  * `prevent_project_hierarchy_cycle()`: Mathematically prevents circular references ($A \rightarrow B \rightarrow A$) and bounds tree depth.
