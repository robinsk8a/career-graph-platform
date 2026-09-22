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
│   ├── migrations/             # Schema versioning (up / down DDL)
│   ├── queries/                # Analytical & operational SQL queries
│   ├── seeds/                  # Master skill/tech catalogs & demo profiles
│   ├── tests/                  # Automated pure-SQL test suites
│   └── schema.sql              # Consolidated schema definition
├── docs/                       # 📚 Architecture & system documentation
│   └── DATABASE_ARCHITECTURE.md# Schema specifications, CTE recipes & data dictionary
├── scripts/                    # 🛠️ Utility and automation scripts
│   └── db.sh                   # Database migration, seed, and test runner
├── docker-compose.yml          # PostgreSQL 18 local container service
├── Makefile                    # Task runner for common operations
├── PROJECT_STATE_AND_HANDOVER.md # Context & future architectural roadmap
└── .env.example                # Environment variables template
```

---

## 🚀 Quick Start

### Prerequisites

- [Docker](https://docs.docker.com/get-docker/) & Docker Compose
- `psql` (PostgreSQL client CLI, optional if running commands inside container)
- `make`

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
make db-up    # Runs 000001_init_schema.up.sql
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

---

## 🛠️ Available Make Commands

| Command | Description |
| :--- | :--- |
| `make help` | Displays list of available commands |
| `make docker-up` | Starts PostgreSQL 18 and pgAdmin containers in background |
| `make docker-down` | Stops containers and cleans up volumes |
| `make docker-logs` | Tails container logs |
| `make pgadmin-up` | Starts pgAdmin container |
| `make db-up` | Applies forward migrations (`000001_init_schema.up.sql`) |
| `make db-down` | Reverts schema (`000001_init_schema.down.sql`) |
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

For complete query patterns, ER diagrams, and recursive roll-up CTE recipes, see [docs/DATABASE_ARCHITECTURE.md](file:///Users/robin/dev/projects/career-graph-platform/docs/DATABASE_ARCHITECTURE.md).

---

## 📖 Roadmap & Planned Stack

- **Backend API**: Go (Chi/Gin/Fiber) + `sqlc` for type-safe database access layer.
- **Frontend Client**: SvelteKit / TypeScript / TailwindCSS with interactive graph visualizers (D3.js / SVG).
- **Handover Details**: See [PROJECT_STATE_AND_HANDOVER.md](file:///Users/robin/dev/projects/career-graph-platform/PROJECT_STATE_AND_HANDOVER.md) for full project specifications and next milestones.
