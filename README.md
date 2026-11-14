# 🌐 Professional Career Graph Platform

[![PostgreSQL 18](https://img.shields.io/badge/PostgreSQL-18-blue.svg?logo=postgresql)](https://www.postgresql.org/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Status: Alpha](https://img.shields.io/badge/Status-1.1.0--alpha-orange.svg)]()

A **Professional Graph API & Multi-Profile Portfolio Platform** designed to replace flat, static resumes with an **evidence-based, bottom-up technical knowledge graph**.

---

## 🌟 Core Highlights

- **Bottom-Up Evidence Flow**: Skills and technologies are validated through linked projects, work experience, education, and certifications, scored with **usage weights (1–10)** and **mastery levels (1–5)**.
- **Compound Project Hierarchies**: Projects can recursively nest into sub-projects and execution phases with loop-prevention triggers and fractional ordering (`sort_order DOUBLE PRECISION`) for fluid drag-and-drop.
- **Modular Competency Pillars (`professional_pillars`)**: Package discrete domains of expertise (e.g., *Backend & Distributed Systems*, *Cloud Infrastructure*, *UI/UX Design Systems*).
- **Composable Career Apex (`master_career_paths`)**: Combine multiple pillars into tailored persona profiles (e.g., *Staff Product Engineer* or *Cloud Systems Architect*) with configurable emphasis weights and unique primary profile constraints.
- **Privacy by Design**: Granular row-level `visibility_level` (`public`, `unlisted`, `private`) to protect proprietary enterprise work and NDAs, paired with tokenized sharing (`share_token`) for recruiter access.
- **Thick Database Pattern**: Strict domain validations, automated `updated_at` triggers, circular hierarchy prevention, and optimized reverse foreign key indexes across all M:N relationships.

---

## 📁 Repository Structure

```text
career-graph-platform/
├── database/                   # 🗄️ PostgreSQL database management
│   ├── migrations/             # Versioned up/down migrations (golang-migrate) — the schema source of truth
│   ├── queries/                # Analytical & operational SQL queries
│   ├── seeds/                  # Master skill/tech catalogs & demo profiles
│   ├── tests/                  # Automated pure-SQL test suites
│   └── schema.sql              # GENERATED snapshot (`make db-schema-dump`) — never edit by hand
├── docs/                       # 📚 Architecture & system documentation
│   └── DATABASE_ARCHITECTURE.md# Schema specifications, CTE recipes & data dictionary
├── scripts/                    # 🛠️ Utility and automation scripts
│   └── db.sh                   # Migration, seed, test & schema-dump runner (all via Docker)
├── docker-compose.yml          # PostgreSQL 18, pgAdmin & golang-migrate services
├── Makefile                    # Task runner for common operations
├── PROJECT_STATE_AND_HANDOVER.md # Context & future architectural roadmap
└── .env.example                # Environment variables template
```

---

## 🚀 Quick Start

### Prerequisites

- [Docker](https://docs.docker.com/get-docker/) & Docker Compose
- `make`

No local `psql` or `migrate` install is needed: migrations run in the `migrate/migrate` container and seeds/tests run `psql` inside the Postgres container.

### 1. Configure Environment

Copy the example environment file:

```bash
cp .env.example .env
```

Default connection parameters:
- **Host**: `localhost`
- **Port**: `5432`
- **Database**: `career_db`
- **User**: `postgres`
- **Password**: `postgres`

### 2. Start PostgreSQL 18

Launch the containerized PostgreSQL database:

```bash
make docker-up
```

### 3. Initialize & Seed Database

Apply schema migrations and load the master technology/skill catalogs along with sample profiles:

```bash
make db-up    # Applies all pending migrations (golang-migrate, tracked in public.schema_migrations)
make db-seed  # Populates tech/skill catalogs and demo profiles
```

*Or perform a full reset (teardown, migrate, seed, and run test suite) in one command:*

```bash
make db-reset
```

### 4. Run Automated Database Tests

Execute the constraint and query validation test suite:

```bash
make db-test
```

### 5. Access pgAdmin (Browser Database GUI)

A containerized instance of pgAdmin 4 runs alongside PostgreSQL:
- **URL**: [http://localhost:5050](http://localhost:5050)
- **Email**: `admin@careergraph.com`
- **Password**: `admin`

To connect to your PostgreSQL instance inside pgAdmin:
- **Host name / address**: `postgres` (or `host.docker.internal`)
- **Port**: `5432`
- **Maintenance database**: `career_db`
- **Username**: `postgres`
- **Password**: `postgres`

### 6. Changing the Schema

1. `make db-new name=add_outcomes` creates `00000N_add_outcomes.up.sql` / `.down.sql`.
2. Write the change in the `up` file and its exact reverse in the `down` file, each wrapped in `BEGIN; … COMMIT;` (use `SET LOCAL search_path TO career, public;` inside the transaction).
3. `make db-up`, then `make db-test`, then `make db-schema-dump` and commit the regenerated `schema.sql` alongside the migration.

If a migration fails, its transaction rolls back and golang-migrate marks that version *dirty*. Fix the file, run `make db-force v=<previous version>`, then `make db-up` again.

---

## 🛠️ Available Make Commands

| Command | Description |
| :--- | :--- |
| `make help` | Displays list of available commands |
| `make docker-up` | Starts PostgreSQL 18 and pgAdmin containers in background |
| `make docker-down` | Stops containers and cleans up volumes |
| `make docker-logs` | Tails container logs |
| `make pgadmin-up` | Starts pgAdmin container |
| `make db-up` | Applies all pending migrations (golang-migrate) |
| `make db-down` | Reverts **all** migrations (drops the `career` schema) |
| `make db-version` | Shows the current migration version |
| `make db-new name=<snake_case>` | Creates the next numbered `up`/`down` migration pair |
| `make db-force v=<N>` | Clears a *dirty* state after a failed migration (marks version N clean) |
| `make db-schema-dump` | Regenerates `database/schema.sql` from the live database |
| `make db-seed` | Seeds catalogs and sample user profiles |
| `make db-test` | Runs pure-SQL constraint & recursive CTE test suites |
| `make db-reset` | Rebuilds database from scratch (`down` $\rightarrow$ `up` $\rightarrow$ `seed` $\rightarrow$ `test`) |

---

## 🏛️ Architecture Overview

The platform uses PostgreSQL 18 as the core single source of truth:

- **Custom Domains**:
  - `email_type`: Regex format validation and lowercase normalization.
  - `url_type`: Strict `http://` / `https://` prefix check.
  - `slug_type`: URL-safe kebab-case format (`^[a-z0-9]+(?:-[a-z0-9]+)*$`).
  - `valid_text_type`: Rejects empty or whitespace-only inputs.
  - `visibility_type`: Value constraint (`public`, `unlisted`, `private`).
- **Data Entities**:
  - `users`, `technologies`, `skills`, `projects`, `experiences`, `educations`, `certifications`, `professional_pillars`, `master_career_paths`, `languages`, `publications`.
- **Integrity & Tree Logic**:
  - `prevent_project_hierarchy_cycle()`: Trigger function executing recursive cycle detection to ensure acyclic project-to-subproject DAGs and bounded hierarchy depth.
  - Composite unique indexes and reverse B-Tree FK indexes on all 12 junction tables to eliminate cascade lock contention.

For complete query patterns, ER diagrams, and recursive roll-up CTE recipes, see [docs/DATABASE_ARCHITECTURE.md](docs/DATABASE_ARCHITECTURE.md).

---

## 📖 Roadmap & Planned Stack

- **Backend API**: Go (Chi/Gin/Fiber) + `sqlc` for type-safe database access layer.
- **Frontend Client**: SvelteKit / TypeScript / TailwindCSS with interactive graph visualizers (D3.js / SVG).
- **Handover Details**: See [PROJECT_STATE_AND_HANDOVER.md](PROJECT_STATE_AND_HANDOVER.md) for full project specifications and next milestones.
