-- =============================================================================
-- CAREER DATABASE DEMO PROFILES SEEDS (v1.0)
-- Schema: career
-- Target Engine: PostgreSQL 18
-- Description: Complete realistic test dataset featuring:
--              1. Primary User: Alex Morgan (Backend Systems Architect)
--              2. Secondary User: Sarah Chen (Frontend & UI/UX Specialist)
--              - 3-Level Compound Project Hierarchy Trees
--              - Full Coverage of all 8 Entity Tables & all 11 M:N Junction Tables
--              - Fractional sort_order indexes for drag-and-drop
--              - Contextual Top-5 ranks (tech_feature_rank, skill_feature_rank)
--              - Multi-Profile Apex (career_paths) with primary/pinned links
-- =============================================================================

SET search_path TO career, public;

-- =============================================================================
-- SECTION 1: DEMO USERS
-- =============================================================================

INSERT INTO users (
    id,
    username,
    email,
    avatar_url,
    full_name,
    preferred_name,
    social_links,
    password_hash,
    auth_provider,
    is_active
) VALUES
    (
        'c0000001-0000-0000-0000-000000000001',
        'alex_morgan',
        'alex.morgan@example.com',
        'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=300&q=80',
        'Alex Morgan',
        'Alex',
        '{
            "github": "https://github.com/alexmorgan",
            "linkedin": "https://linkedin.com/in/alexmorgan",
            "website": "https://alexmorgan.dev"
        }'::jsonb,
        '$2a$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewdBPj4L5xP1s.yG',
        'local',
        TRUE
    ),
    (
        'c0000001-0000-0000-0000-000000000002',
        'sarah_chen',
        'sarah.chen@example.com',
        'https://images.unsplash.com/photo-1517841905240-472988babdf9?auto=format&fit=crop&w=300&q=80',
        'Sarah Chen',
        'Sarah',
        '{
            "github": "https://github.com/sarahchen",
            "linkedin": "https://linkedin.com/in/sarahchen",
            "dribbble": "https://dribbble.com/sarahchen"
        }'::jsonb,
        '$2a$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewdBPj4L5xP1s.yG',
        'local',
        TRUE
    )
ON CONFLICT (id) DO NOTHING;


-- =============================================================================
-- SECTION 2: WORK EXPERIENCES
-- =============================================================================

INSERT INTO experiences (
    id,
    user_id,
    company,
    role,
    description,
    start_date,
    end_date,
    is_current,
    sort_order,
    visibility_level
) VALUES
    -- Alex Morgan Experiences
    (
        'e0000001-0000-0000-0000-000000000001',
        'c0000001-0000-0000-0000-000000000001',
        'FinTech Global Solutions',
        'Principal Backend Architect',
        'Architected ultra-low latency transaction processing pipeline and led PostgreSQL performance optimization across distributed clusters.',
        '2023-01-01',
        NULL,
        TRUE,
        1.0,
        'public'
    ),
    (
        'e0000001-0000-0000-0000-000000000002',
        'c0000001-0000-0000-0000-000000000001',
        'CloudScale Systems',
        'Senior Full Stack Engineer',
        'Engineered high-concurrency microservices in Go, automated CI/CD pipelines, and built real-time analytics dashboards.',
        '2020-03-01',
        '2022-12-31',
        FALSE,
        2.0,
        'public'
    ),
    -- Sarah Chen Experiences
    (
        'e0000001-0000-0000-0000-000000000003',
        'c0000001-0000-0000-0000-000000000002',
        'DesignFlow Labs',
        'Lead Frontend & Design Systems Architect',
        'Spearheaded modern SvelteKit/Tailwind design system and accessible micro-frontend architecture.',
        '2022-06-01',
        NULL,
        TRUE,
        1.0,
        'public'
    )
ON CONFLICT (id) DO NOTHING;


-- =============================================================================
-- SECTION 3: ACADEMIC BACKGROUND (EDUCATIONS)
-- =============================================================================

INSERT INTO educations (
    id,
    user_id,
    institution,
    degree,
    field_of_study,
    start_date,
    end_date,
    is_current,
    description,
    sort_order,
    visibility_level
) VALUES
    (
        'f0000001-0000-0000-0000-000000000001',
        'c0000001-0000-0000-0000-000000000001',
        'Massachusetts Institute of Technology (MIT)',
        'Bachelor of Science',
        'Computer Science & Engineering',
        '2016-09-01',
        '2020-05-30',
        FALSE,
        'Focused on Distributed Systems, Advanced Database Internals, and Graph Algorithms. Graduated with Honors.',
        1.0,
        'public'
    ),
    (
        'f0000001-0000-0000-0000-000000000002',
        'c0000001-0000-0000-0000-000000000002',
        'Stanford University',
        'Bachelor of Science',
        'Human-Computer Interaction (HCI)',
        '2017-09-01',
        '2021-06-15',
        FALSE,
        'Specialized in Interaction Design, Web Standards, Cognitive Psychology, and UI Performance.',
        1.0,
        'public'
    )
ON CONFLICT (id) DO NOTHING;


-- =============================================================================
-- SECTION 4: CERTIFICATIONS
-- =============================================================================

INSERT INTO certifications (
    id,
    user_id,
    name,
    issuing_organization,
    credential_url,
    issue_date,
    expiration_date,
    is_current,
    description,
    sort_order,
    visibility_level
) VALUES
    (
        'c7000001-0000-0000-0000-000000000001',
        'c0000001-0000-0000-0000-000000000001',
        'AWS Certified Solutions Architect - Professional',
        'Amazon Web Services',
        'https://aws.amazon.com/verification/AWS-PRO-789012',
        '2023-04-15',
        '2026-04-15',
        TRUE,
        'Advanced technical skills and experience designing distributed applications and systems on AWS.',
        1.0,
        'public'
    ),
    (
        'c7000001-0000-0000-0000-000000000002',
        'c0000001-0000-0000-0000-000000000001',
        'Certified Kubernetes Administrator (CKA)',
        'Cloud Native Computing Foundation (CNCF)',
        'https://www.cncf.io/certification/cka/verify-456123',
        '2022-08-10',
        '2025-08-10',
        TRUE,
        'Demonstrates mastery of installing, configuring, and managing production-grade Kubernetes clusters.',
        2.0,
        'public'
    ),
    (
        'c7000001-0000-0000-0000-000000000003',
        'c0000001-0000-0000-0000-000000000002',
        'NN/g UX Master Certified',
        'Nielsen Norman Group',
        'https://www.nngroup.com/ux-certification/verify/NNG-889900',
        '2023-01-20',
        NULL,
        TRUE,
        'Master certification in User Experience Research, Interaction Design, and Accessibility Compliance.',
        1.0,
        'public'
    )
ON CONFLICT (id) DO NOTHING;


-- =============================================================================
-- SECTION 5: LANGUAGES & PUBLICATIONS
-- =============================================================================

INSERT INTO languages (id, user_id, language, proficiency, sort_order, visibility_level) VALUES
    ('30000001-0000-0000-0000-000000000001', 'c0000001-0000-0000-0000-000000000001', 'English', 'native', 1.0, 'public'),
    ('30000001-0000-0000-0000-000000000002', 'c0000001-0000-0000-0000-000000000001', 'Spanish', 'fluent', 2.0, 'public'),
    ('30000001-0000-0000-0000-000000000003', 'c0000001-0000-0000-0000-000000000002', 'English', 'native', 1.0, 'public'),
    ('30000001-0000-0000-0000-000000000004', 'c0000001-0000-0000-0000-000000000002', 'Mandarin', 'fluent', 2.0, 'public')
ON CONFLICT (id) DO NOTHING;

INSERT INTO publications (
    id,
    user_id,
    title,
    publication_type,
    publication_date,
    url,
    description,
    sort_order
) VALUES
    (
        '47000001-0000-0000-0000-000000000001',
        'c0000001-0000-0000-0000-000000000001',
        'High-Performance Graph Queries on PostgreSQL 18: Recursive CTE Optimization',
        'whitepaper',
        '2025-11-15',
        'https://alexmorgan.dev/publications/postgres-graph-cte',
        'Exploration of thick database architectures, fractional indexing, and PL/pgSQL cycle-prevention triggers for acyclic graph hierarchies.',
        1.0
    ),
    (
        '47000001-0000-0000-0000-000000000002',
        'c0000001-0000-0000-0000-000000000002',
        'Fluid Micro-Interactions and Accessible Design Tokens in SvelteKit',
        'article',
        '2025-08-10',
        'https://sarahchen.design/writing/fluid-design-tokens-sveltekit',
        'Architecting accessible, tokenized component libraries with sub-millisecond interaction feedback in modern browsers.',
        1.0
    )
ON CONFLICT (id) DO NOTHING;


-- =============================================================================
-- SECTION 6: COMPOUND HIERARCHICAL PROJECTS (3-Level System Tree)
-- =============================================================================

INSERT INTO projects (
    id,
    user_id,
    parent_id,
    title,
    description,
    start_date,
    end_date,
    is_current,
    project_type,
    display_mode,
    sort_order,
    custom_data
) VALUES
    -- Level 1: Root System (Alex Morgan)
    (
        'd0000001-0000-0000-0000-000000000001',
        'c0000001-0000-0000-0000-000000000001',
        NULL,
        'Career Graph & Portfolio Platform',
        'Evidence-based professional knowledge graph replacing static CVs with dynamic technical competency trees.',
        '2026-01-01',
        NULL,
        TRUE,
        'system',
        'public_standalone',
        1.0,
        '{"architecture": "monorepo", "tier": "enterprise"}'::jsonb
    ),
    -- Level 2: Component 1 (Database)
    (
        'd0000001-0000-0000-0000-000000000002',
        'c0000001-0000-0000-0000-000000000001',
        'd0000001-0000-0000-0000-000000000001',
        'Phase 1: PostgreSQL 18 Thick Database Engine',
        'Strict DDL with custom domains, cycle-prevention triggers, fractional indexing, and reverse B-Tree FK indexes.',
        '2026-01-01',
        '2026-02-15',
        FALSE,
        'component',
        'public_standalone',
        1.0,
        '{"engine": "PostgreSQL 18", "tables_count": 19}'::jsonb
    ),
    -- Level 2: Component 2 (Backend API)
    (
        'd0000001-0000-0000-0000-000000000003',
        'c0000001-0000-0000-0000-000000000001',
        'd0000001-0000-0000-0000-000000000001',
        'Phase 2: Go Clean Architecture REST API',
        'High-throughput HTTP service built with Chi router, sqlc type-safe query generation, and pgx/v5 connection pooling.',
        '2026-02-16',
        NULL,
        TRUE,
        'component',
        'public_standalone',
        2.0,
        '{"runtime": "Go 1.23", "pattern": "Clean Architecture"}'::jsonb
    ),
    -- Level 2: Component 3 (Frontend)
    (
        'd0000001-0000-0000-0000-000000000004',
        'c0000001-0000-0000-0000-000000000001',
        'd0000001-0000-0000-0000-000000000001',
        'Phase 3: SvelteKit Interactive Graph Client',
        'Reactive multi-profile dashboard with drag-and-drop fractional reordering and canvas graph visualizers.',
        '2026-04-01',
        NULL,
        TRUE,
        'component',
        'public_standalone',
        3.0,
        '{"framework": "SvelteKit", "styles": "TailwindCSS"}'::jsonb
    ),
    -- Level 3: Milestone / Sub-component under Database
    (
        'd0000001-0000-0000-0000-000000000005',
        'c0000001-0000-0000-0000-000000000001',
        'd0000001-0000-0000-0000-000000000002',
        'Hierarchical Cycle-Detection PL/pgSQL Trigger',
        'Algorithmic recursive tree validation preventing circular references and enforcing maximum depth boundaries natively in SQL.',
        '2026-01-10',
        '2026-01-20',
        FALSE,
        'milestone',
        'nested_only',
        1.0,
        '{"max_depth": 20, "language": "PL/pgSQL"}'::jsonb
    ),
    -- Sarah Chen Project: Design System
    (
        'd0000001-0000-0000-0000-000000000006',
        'c0000001-0000-0000-0000-000000000002',
        NULL,
        'Aura: Unified Design System & Accessible Component Library',
        'Accessible, multi-brand design tokens and atomic components implemented in Svelte and Figma.',
        '2025-03-01',
        NULL,
        TRUE,
        'system',
        'public_standalone',
        1.0,
        '{"wcag_target": "AAA", "figma_sync": true}'::jsonb
    ),
    -- Alex Morgan: Confidential Enterprise Project (Private Visibility Level)
    (
        'd0000001-0000-0000-0000-000000000007',
        'c0000001-0000-0000-0000-000000000001',
        NULL,
        'Enterprise Multi-Tenant Settlement Engine',
        'High-throughput banking settlement pipeline under strict client NDA.',
        '2024-05-01',
        '2025-12-01',
        FALSE,
        'system',
        'public_standalone',
        4.0,
        '{"confidential": true, "client": "Tier-1 Investment Bank"}'::jsonb
    )
ON CONFLICT (id) DO NOTHING;

-- Set private visibility on the confidential project
UPDATE projects SET visibility_level = 'private' WHERE id = 'd0000001-0000-0000-0000-000000000007';


-- =============================================================================
-- SECTION 7: PROFESSIONAL PILLARS & COMPOSABLE MASTER CAREER PATHS
-- =============================================================================

--------------------------------------------------------------------------------
-- 7.1 PROFESSIONAL PILLARS (Modular Competency Building Blocks)
--------------------------------------------------------------------------------
INSERT INTO professional_pillars (
    id,
    user_id,
    title,
    slug,
    summary,
    visibility_level,
    sort_order
) VALUES
    -- Alex Morgan: Pillar 1 (Backend Systems)
    (
        'e7000001-0000-0000-0000-000000000001',
        'c0000001-0000-0000-0000-000000000001',
        'Backend & Distributed Systems',
        'backend-distributed-systems',
        'Specializing in high-concurrency Go services, thick PostgreSQL relational modeling, distributed consensus, and low-latency database tuning.',
        'public',
        1.0
    ),
    -- Alex Morgan: Pillar 2 (Cloud Infrastructure & Automation)
    (
        'e7000001-0000-0000-0000-000000000002',
        'c0000001-0000-0000-0000-000000000001',
        'Cloud Infrastructure & Automation',
        'cloud-infrastructure-automation',
        'Designing zero-downtime CI/CD workflows, Docker/Kubernetes container orchestration, and reproducible infrastructure as code on AWS.',
        'public',
        2.0
    ),
    -- Alex Morgan: Pillar 3 (Full-Stack Product Engineering)
    (
        'e7000001-0000-0000-0000-000000000003',
        'c0000001-0000-0000-0000-000000000001',
        'Full-Stack Product Engineering',
        'fullstack-product-engineering',
        'Delivering end-to-end user-facing products with SvelteKit, TypeScript, type-safe API generation, and telemetry-driven feature iterations.',
        'public',
        3.0
    ),
    -- Sarah Chen: Pillar 1 (UI/UX Design Systems)
    (
        'e7000001-0000-0000-0000-000000000004',
        'c0000001-0000-0000-0000-000000000002',
        'UI/UX & Design Systems',
        'ui-ux-design-systems',
        'Architecting multi-brand design tokens, accessible components in Figma, and human-centered design guidelines.',
        'public',
        1.0
    ),
    -- Sarah Chen: Pillar 2 (Creative Frontend Engineering)
    (
        'e7000001-0000-0000-0000-000000000005',
        'c0000001-0000-0000-0000-000000000002',
        'Creative Frontend Engineering',
        'creative-frontend-engineering',
        'Translating complex design concepts into production-grade SvelteKit, Tailwind CSS, and performant micro-interactions.',
        'public',
        2.0
    )
ON CONFLICT (id) DO NOTHING;


--------------------------------------------------------------------------------
-- 7.2 MASTER CAREER PATHS (Composable Multi-Pillar Apex Profiles)
--------------------------------------------------------------------------------
INSERT INTO master_career_paths (
    id,
    user_id,
    title,
    slug,
    headline,
    summary,
    is_primary,
    visibility_level,
    share_token,
    sort_order
) VALUES
    -- Alex Morgan: Master Path 1 (Primary: Hybrid Systems & Product Engineer)
    (
        'a7000001-0000-0000-0000-000000000001',
        'c0000001-0000-0000-0000-000000000001',
        'Hybrid Systems & Product Engineer',
        'hybrid-systems-product-engineer',
        'Bridging distributed database engines, automated cloud pipelines, and craft product engineering.',
        'A comprehensive comb-shaped technical profile combining deep distributed systems architecture with product execution speed and workflow automation.',
        TRUE, -- Primary profile for Alex
        'public',
        '11111111-1111-1111-1111-111111111111',
        1.0
    ),
    -- Alex Morgan: Master Path 2 (Alternative: Principal Systems Architect)
    (
        'a7000001-0000-0000-0000-000000000002',
        'c0000001-0000-0000-0000-000000000001',
        'Principal Systems Architect',
        'principal-systems-architect',
        'Staff-level systems engineering focused on backend data integrity and cloud platform automation.',
        'Tailored executive profile for enterprise infrastructure and high-concurrency platform engineering roles.',
        FALSE,
        'unlisted',
        '22222222-2222-2222-2222-222222222222',
        2.0
    ),
    -- Sarah Chen: Master Path (Primary: Design Technologist)
    (
        'a7000001-0000-0000-0000-000000000003',
        'c0000001-0000-0000-0000-000000000002',
        'Staff UI/UX Design Technologist',
        'design-technologist',
        'Harmonizing design tokens in Figma with production SvelteKit/TypeScript components.',
        'Design engineering lead delivering end-to-end accessible design systems and high-craft digital experiences.',
        TRUE, -- Primary profile for Sarah
        'public',
        '33333333-3333-3333-3333-333333333333',
        1.0
    )
ON CONFLICT (id) DO NOTHING;


-- =============================================================================
-- SECTION 8: ALL 12 JUNCTION RELATIONSHIPS & GRAPH CONNECTIONS
-- =============================================================================

--------------------------------------------------------------------------------
-- 8.1 MASTER CAREER PATHS <-> PROFESSIONAL PILLARS (Composable M:N)
--------------------------------------------------------------------------------
INSERT INTO master_paths_pillars (user_id, master_career_path_id, pillar_id, emphasis_weight, sort_order) VALUES
    -- Alex Master Path 1: Hybrid Systems & Product Engineer (Composes all 3 pillars)
    ('c0000001-0000-0000-0000-000000000001', 'a7000001-0000-0000-0000-000000000001', 'e7000001-0000-0000-0000-000000000001', 10, 1.0), -- Backend Systems (Emphasis: 10)
    ('c0000001-0000-0000-0000-000000000001', 'a7000001-0000-0000-0000-000000000001', 'e7000001-0000-0000-0000-000000000002', 8,  2.0), -- Cloud & Automation (Emphasis: 8)
    ('c0000001-0000-0000-0000-000000000001', 'a7000001-0000-0000-0000-000000000001', 'e7000001-0000-0000-0000-000000000003', 9,  3.0), -- Full-Stack Product (Emphasis: 9)

    -- Alex Master Path 2: Principal Systems Architect (Pillars 1 & 2 only)
    ('c0000001-0000-0000-0000-000000000001', 'a7000001-0000-0000-0000-000000000002', 'e7000001-0000-0000-0000-000000000001', 10, 1.0), -- Backend Systems (Emphasis: 10)
    ('c0000001-0000-0000-0000-000000000001', 'a7000001-0000-0000-0000-000000000002', 'e7000001-0000-0000-0000-000000000002', 10, 2.0), -- Cloud & Automation (Emphasis: 10)

    -- Sarah Master Path: Design Technologist (Composes Pillars 4 & 5)
    ('c0000001-0000-0000-0000-000000000002', 'a7000001-0000-0000-0000-000000000003', 'e7000001-0000-0000-0000-000000000004', 10, 1.0), -- UI/UX Design Systems (Emphasis: 10)
    ('c0000001-0000-0000-0000-000000000002', 'a7000001-0000-0000-0000-000000000003', 'e7000001-0000-0000-0000-000000000005', 9,  2.0)  -- Creative Frontend (Emphasis: 9)
ON CONFLICT (master_career_path_id, pillar_id) DO NOTHING;

--------------------------------------------------------------------------------
-- 8.2 PROJECTS <-> TECHNOLOGIES
--------------------------------------------------------------------------------
INSERT INTO projects_technologies (project_id, technology_id, tech_relevance_weight, tech_mastery_level, tech_feature_rank) VALUES
    -- Alex: Root Platform
    ('d0000001-0000-0000-0000-000000000001', 'a0000001-0000-0000-0000-000000000020', 10, 5, 1), -- PostgreSQL (Rank 1)
    ('d0000001-0000-0000-0000-000000000001', 'a0000001-0000-0000-0000-000000000001', 10, 5, 2), -- Go (Rank 2)
    ('d0000001-0000-0000-0000-000000000001', 'a0000001-0000-0000-0000-000000000011', 9, 4, 3),  -- SvelteKit (Rank 3)
    ('d0000001-0000-0000-0000-000000000001', 'a0000001-0000-0000-0000-000000000025', 8, 5, 4),  -- Docker (Rank 4)
    ('d0000001-0000-0000-0000-000000000001', 'a0000001-0000-0000-0000-000000000002', 8, 4, 5),  -- TypeScript (Rank 5)

    -- Alex: Phase 1 (Database)
    ('d0000001-0000-0000-0000-000000000002', 'a0000001-0000-0000-0000-000000000020', 10, 5, 1), -- PostgreSQL (Rank 1)
    ('d0000001-0000-0000-0000-000000000002', 'a0000001-0000-0000-0000-000000000004', 10, 5, 2), -- SQL (Rank 2)
    ('d0000001-0000-0000-0000-000000000002', 'a0000001-0000-0000-0000-000000000025', 7, 4, NULL), -- Docker

    -- Alex: Phase 2 (Go API)
    ('d0000001-0000-0000-0000-000000000003', 'a0000001-0000-0000-0000-000000000001', 10, 5, 1), -- Go (Rank 1)
    ('d0000001-0000-0000-0000-000000000003', 'a0000001-0000-0000-0000-000000000013', 9, 5, 2),  -- Chi (Rank 2)
    ('d0000001-0000-0000-0000-000000000003', 'a0000001-0000-0000-0000-000000000037', 9, 5, 3),  -- sqlc (Rank 3)
    ('d0000001-0000-0000-0000-000000000003', 'a0000001-0000-0000-0000-000000000021', 8, 4, 4),  -- Redis (Rank 4)

    -- Alex: Phase 3 (Frontend)
    ('d0000001-0000-0000-0000-000000000004', 'a0000001-0000-0000-0000-000000000011', 10, 5, 1), -- SvelteKit (Rank 1)
    ('d0000001-0000-0000-0000-000000000004', 'a0000001-0000-0000-0000-000000000002', 10, 5, 2), -- TypeScript (Rank 2)
    ('d0000001-0000-0000-0000-000000000004', 'a0000001-0000-0000-0000-000000000018', 9, 4, 3),  -- Tailwind CSS (Rank 3)
    ('d0000001-0000-0000-0000-000000000004', 'a0000001-0000-0000-0000-000000000036', 8, 4, 4),  -- Vite (Rank 4)

    -- Sarah: Aura Design System
    ('d0000001-0000-0000-0000-000000000006', 'a0000001-0000-0000-0000-000000000035', 10, 5, 1), -- Figma (Rank 1)
    ('d0000001-0000-0000-0000-000000000006', 'a0000001-0000-0000-0000-000000000012', 10, 5, 2), -- Svelte (Rank 2)
    ('d0000001-0000-0000-0000-000000000006', 'a0000001-0000-0000-0000-000000000018', 10, 5, 3), -- Tailwind (Rank 3)
    ('d0000001-0000-0000-0000-000000000006', 'a0000001-0000-0000-0000-000000000002', 9, 4, 4)   -- TypeScript (Rank 4)
ON CONFLICT (project_id, technology_id) DO NOTHING;

--------------------------------------------------------------------------------
-- 8.3 PROJECTS <-> SKILLS
--------------------------------------------------------------------------------
INSERT INTO projects_skills (project_id, skill_id, skill_relevance_weight, skill_mastery_level, skill_feature_rank) VALUES
    ('d0000001-0000-0000-0000-000000000001', 'b0000001-0000-0000-0000-000000000010', 10, 5, 1), -- Clean Architecture (Rank 1)
    ('d0000001-0000-0000-0000-000000000001', 'b0000001-0000-0000-0000-000000000009', 9, 5, 2),  -- DDD (Rank 2)
    ('d0000001-0000-0000-0000-000000000001', 'b0000001-0000-0000-0000-000000000013', 9, 5, 3),  -- RESTful API Design (Rank 3)
    ('d0000001-0000-0000-0000-000000000001', 'b0000001-0000-0000-0000-000000000011', 8, 4, 4),  -- CI/CD Pipelines (Rank 4)
    ('d0000001-0000-0000-0000-000000000002', 'b0000001-0000-0000-0000-000000000003', 10, 5, 1), -- Problem Solving (Rank 1)
    ('d0000001-0000-0000-0000-000000000006', 'b0000001-0000-0000-0000-000000000016', 10, 5, 1), -- Design Systems (Rank 1)
    ('d0000001-0000-0000-0000-000000000006', 'b0000001-0000-0000-0000-000000000014', 10, 5, 2)  -- UI/UX Design (Rank 2)
ON CONFLICT (project_id, skill_id) DO NOTHING;

--------------------------------------------------------------------------------
-- 8.4 EXPERIENCES <-> TECHNOLOGIES & SKILLS
--------------------------------------------------------------------------------
INSERT INTO experiences_technologies (experience_id, technology_id, tech_relevance_weight, tech_mastery_level) VALUES
    ('e0000001-0000-0000-0000-000000000001', 'a0000001-0000-0000-0000-000000000001', 10, 5), -- Go
    ('e0000001-0000-0000-0000-000000000001', 'a0000001-0000-0000-0000-000000000020', 10, 5), -- PostgreSQL
    ('e0000001-0000-0000-0000-000000000001', 'a0000001-0000-0000-0000-000000000026', 8, 4),  -- Kubernetes
    ('e0000001-0000-0000-0000-000000000001', 'a0000001-0000-0000-0000-000000000027', 9, 5),  -- AWS
    ('e0000001-0000-0000-0000-000000000002', 'a0000001-0000-0000-0000-000000000002', 9, 5),  -- TypeScript
    ('e0000001-0000-0000-0000-000000000002', 'a0000001-0000-0000-0000-000000000016', 8, 4),  -- React
    ('e0000001-0000-0000-0000-000000000003', 'a0000001-0000-0000-0000-000000000011', 10, 5), -- SvelteKit
    ('e0000001-0000-0000-0000-000000000003', 'a0000001-0000-0000-0000-000000000035', 10, 5)  -- Figma
ON CONFLICT (experience_id, technology_id) DO NOTHING;

INSERT INTO experiences_skills (experience_id, skill_id, skill_relevance_weight, skill_mastery_level) VALUES
    ('e0000001-0000-0000-0000-000000000001', 'b0000001-0000-0000-0000-000000000001', 10, 5), -- Technical Leadership
    ('e0000001-0000-0000-0000-000000000001', 'b0000001-0000-0000-0000-000000000012', 10, 5), -- Microservices
    ('e0000001-0000-0000-0000-000000000002', 'b0000001-0000-0000-0000-000000000006', 8, 4),  -- Scrum
    ('e0000001-0000-0000-0000-000000000003', 'b0000001-0000-0000-0000-000000000016', 10, 5)  -- Design Systems
ON CONFLICT (experience_id, skill_id) DO NOTHING;

--------------------------------------------------------------------------------
-- 8.5 EDUCATIONS <-> TECHNOLOGIES & SKILLS
--------------------------------------------------------------------------------
INSERT INTO educations_technologies (education_id, technology_id, tech_relevance_weight) VALUES
    ('f0000001-0000-0000-0000-000000000001', 'a0000001-0000-0000-0000-000000000004', 9),  -- SQL
    ('f0000001-0000-0000-0000-000000000001', 'a0000001-0000-0000-0000-000000000007', 8),  -- C++
    ('f0000001-0000-0000-0000-000000000001', 'a0000001-0000-0000-0000-000000000032', 8),  -- Linux
    ('f0000001-0000-0000-0000-000000000002', 'a0000001-0000-0000-0000-000000000008', 9),  -- HTML5
    ('f0000001-0000-0000-0000-000000000002', 'a0000001-0000-0000-0000-000000000009', 9)   -- CSS3
ON CONFLICT (education_id, technology_id) DO NOTHING;

INSERT INTO educations_skills (education_id, skill_id, skill_relevance_weight) VALUES
    ('f0000001-0000-0000-0000-000000000001', 'b0000001-0000-0000-0000-000000000003', 10), -- Problem Solving
    ('f0000001-0000-0000-0000-000000000001', 'b0000001-0000-0000-0000-000000000008', 8),  -- TDD
    ('f0000001-0000-0000-0000-000000000002', 'b0000001-0000-0000-0000-000000000014', 10), -- UI/UX Design
    ('f0000001-0000-0000-0000-000000000002', 'b0000001-0000-0000-0000-000000000015', 9)   -- Wireframing
ON CONFLICT (education_id, skill_id) DO NOTHING;

--------------------------------------------------------------------------------
-- 8.6 CERTIFICATIONS <-> TECHNOLOGIES & SKILLS
--------------------------------------------------------------------------------
INSERT INTO certifications_technologies (certification_id, technology_id, tech_relevance_weight) VALUES
    ('c7000001-0000-0000-0000-000000000001', 'a0000001-0000-0000-0000-000000000027', 10), -- AWS
    ('c7000001-0000-0000-0000-000000000002', 'a0000001-0000-0000-0000-000000000026', 10), -- Kubernetes
    ('c7000001-0000-0000-0000-000000000002', 'a0000001-0000-0000-0000-000000000025', 9),  -- Docker
    ('c7000001-0000-0000-0000-000000000003', 'a0000001-0000-0000-0000-000000000035', 10)  -- Figma
ON CONFLICT (certification_id, technology_id) DO NOTHING;

INSERT INTO certifications_skills (certification_id, skill_id, skill_relevance_weight) VALUES
    ('c7000001-0000-0000-0000-000000000001', 'b0000001-0000-0000-0000-000000000012', 9),  -- Microservices
    ('c7000001-0000-0000-0000-000000000002', 'b0000001-0000-0000-0000-000000000011', 9),  -- CI/CD
    ('c7000001-0000-0000-0000-000000000003', 'b0000001-0000-0000-0000-000000000014', 10), -- UI/UX Design
    ('c7000001-0000-0000-0000-000000000003', 'b0000001-0000-0000-0000-000000000015', 9)   -- Wireframing
ON CONFLICT (certification_id, skill_id) DO NOTHING;

--------------------------------------------------------------------------------
-- 8.7 PROFESSIONAL PILLARS <-> TECHNOLOGIES, SKILLS & PINNED PROJECTS
--------------------------------------------------------------------------------
-- Alex Pillar 1: Backend & Distributed Systems
INSERT INTO pillars_technologies (pillar_id, technology_id, importance_weight) VALUES
    ('e7000001-0000-0000-0000-000000000001', 'a0000001-0000-0000-0000-000000000001', 10), -- Go
    ('e7000001-0000-0000-0000-000000000001', 'a0000001-0000-0000-0000-000000000020', 10), -- PostgreSQL
    ('e7000001-0000-0000-0000-000000000001', 'a0000001-0000-0000-0000-000000000021', 8)   -- Redis
ON CONFLICT (pillar_id, technology_id) DO NOTHING;

INSERT INTO pillars_skills (pillar_id, skill_id, importance_weight) VALUES
    ('e7000001-0000-0000-0000-000000000001', 'b0000001-0000-0000-0000-000000000010', 10), -- Clean Architecture
    ('e7000001-0000-0000-0000-000000000001', 'b0000001-0000-0000-0000-000000000012', 9)   -- Microservices
ON CONFLICT (pillar_id, skill_id) DO NOTHING;

INSERT INTO pillars_projects (user_id, pillar_id, project_id, sort_order, is_pinned, relevance_weight) VALUES
    ('c0000001-0000-0000-0000-000000000001', 'e7000001-0000-0000-0000-000000000001', 'd0000001-0000-0000-0000-000000000001', 1.0, TRUE, 10),
    ('c0000001-0000-0000-0000-000000000001', 'e7000001-0000-0000-0000-000000000001', 'd0000001-0000-0000-0000-000000000002', 2.0, TRUE, 10)
ON CONFLICT (pillar_id, project_id) DO NOTHING;

-- Alex Pillar 2: Cloud Infrastructure & Automation
INSERT INTO pillars_technologies (pillar_id, technology_id, importance_weight) VALUES
    ('e7000001-0000-0000-0000-000000000002', 'a0000001-0000-0000-0000-000000000025', 10), -- Docker
    ('e7000001-0000-0000-0000-000000000002', 'a0000001-0000-0000-0000-000000000026', 10), -- Kubernetes
    ('e7000001-0000-0000-0000-000000000002', 'a0000001-0000-0000-0000-000000000027', 9)   -- AWS
ON CONFLICT (pillar_id, technology_id) DO NOTHING;

INSERT INTO pillars_skills (pillar_id, skill_id, importance_weight) VALUES
    ('e7000001-0000-0000-0000-000000000002', 'b0000001-0000-0000-0000-000000000011', 10)  -- CI/CD Pipelines
ON CONFLICT (pillar_id, skill_id) DO NOTHING;

INSERT INTO pillars_projects (user_id, pillar_id, project_id, sort_order, is_pinned, relevance_weight) VALUES
    ('c0000001-0000-0000-0000-000000000001', 'e7000001-0000-0000-0000-000000000002', 'd0000001-0000-0000-0000-000000000001', 1.0, TRUE, 8)
ON CONFLICT (pillar_id, project_id) DO NOTHING;

-- Alex Pillar 3: Full-Stack Product Engineering
INSERT INTO pillars_technologies (pillar_id, technology_id, importance_weight) VALUES
    ('e7000001-0000-0000-0000-000000000003', 'a0000001-0000-0000-0000-000000000011', 10), -- SvelteKit
    ('e7000001-0000-0000-0000-000000000003', 'a0000001-0000-0000-0000-000000000002', 10), -- TypeScript
    ('e7000001-0000-0000-0000-000000000003', 'a0000001-0000-0000-0000-000000000001', 8)   -- Go
ON CONFLICT (pillar_id, technology_id) DO NOTHING;

INSERT INTO pillars_skills (pillar_id, skill_id, importance_weight) VALUES
    ('e7000001-0000-0000-0000-000000000003', 'b0000001-0000-0000-0000-000000000001', 10), -- Technical Leadership
    ('e7000001-0000-0000-0000-000000000003', 'b0000001-0000-0000-0000-000000000006', 9)   -- Scrum
ON CONFLICT (pillar_id, skill_id) DO NOTHING;

INSERT INTO pillars_projects (user_id, pillar_id, project_id, sort_order, is_pinned, relevance_weight) VALUES
    ('c0000001-0000-0000-0000-000000000001', 'e7000001-0000-0000-0000-000000000003', 'd0000001-0000-0000-0000-000000000001', 1.0, TRUE, 9),
    ('c0000001-0000-0000-0000-000000000001', 'e7000001-0000-0000-0000-000000000003', 'd0000001-0000-0000-0000-000000000004', 2.0, TRUE, 10)
ON CONFLICT (pillar_id, project_id) DO NOTHING;

-- Sarah Pillar 1: UI/UX & Design Systems
INSERT INTO pillars_technologies (pillar_id, technology_id, importance_weight) VALUES
    ('e7000001-0000-0000-0000-000000000004', 'a0000001-0000-0000-0000-000000000035', 10), -- Figma
    ('e7000001-0000-0000-0000-000000000004', 'a0000001-0000-0000-0000-000000000018', 9)   -- Tailwind CSS
ON CONFLICT (pillar_id, technology_id) DO NOTHING;

INSERT INTO pillars_skills (pillar_id, skill_id, importance_weight) VALUES
    ('e7000001-0000-0000-0000-000000000004', 'b0000001-0000-0000-0000-000000000016', 10), -- Design Systems
    ('e7000001-0000-0000-0000-000000000004', 'b0000001-0000-0000-0000-000000000014', 10)  -- UI/UX Design
ON CONFLICT (pillar_id, skill_id) DO NOTHING;

INSERT INTO pillars_projects (user_id, pillar_id, project_id, sort_order, is_pinned, relevance_weight) VALUES
    ('c0000001-0000-0000-0000-000000000002', 'e7000001-0000-0000-0000-000000000004', 'd0000001-0000-0000-0000-000000000006', 1.0, TRUE, 10)
ON CONFLICT (pillar_id, project_id) DO NOTHING;

-- Sarah Pillar 2: Creative Frontend Engineering
INSERT INTO pillars_technologies (pillar_id, technology_id, importance_weight) VALUES
    ('e7000001-0000-0000-0000-000000000005', 'a0000001-0000-0000-0000-000000000012', 10), -- Svelte
    ('e7000001-0000-0000-0000-000000000005', 'a0000001-0000-0000-0000-000000000002', 10), -- TypeScript
    ('e7000001-0000-0000-0000-000000000005', 'a0000001-0000-0000-0000-000000000018', 9)   -- Tailwind CSS
ON CONFLICT (pillar_id, technology_id) DO NOTHING;

INSERT INTO pillars_skills (pillar_id, skill_id, importance_weight) VALUES
    ('e7000001-0000-0000-0000-000000000005', 'b0000001-0000-0000-0000-000000000014', 10)  -- UI/UX Design
ON CONFLICT (pillar_id, skill_id) DO NOTHING;

INSERT INTO pillars_projects (user_id, pillar_id, project_id, sort_order, is_pinned, relevance_weight) VALUES
    ('c0000001-0000-0000-0000-000000000002', 'e7000001-0000-0000-0000-000000000005', 'd0000001-0000-0000-0000-000000000006', 1.0, TRUE, 9)
ON CONFLICT (pillar_id, project_id) DO NOTHING;

-- =============================================================================
-- SECTION 9: EXPLICIT VISIBILITY
-- Since migration 000002 new items default to 'private'. Demo content is
-- published explicitly; Alex's confidential settlement engine stays private.
-- =============================================================================
UPDATE projects
SET visibility_level = 'public'
WHERE user_id IN ('c0000001-0000-0000-0000-000000000001', 'c0000001-0000-0000-0000-000000000002')
  AND id <> 'd0000001-0000-0000-0000-000000000007';

UPDATE publications
SET visibility_level = 'public'
WHERE user_id IN ('c0000001-0000-0000-0000-000000000001', 'c0000001-0000-0000-0000-000000000002');

UPDATE professional_pillars
SET visibility_level = 'public'
WHERE user_id IN ('c0000001-0000-0000-0000-000000000001', 'c0000001-0000-0000-0000-000000000002');

UPDATE master_career_paths
SET visibility_level = 'public'
WHERE user_id IN ('c0000001-0000-0000-0000-000000000001', 'c0000001-0000-0000-0000-000000000002');
