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
    sort_order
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
        1.0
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
        2.0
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
        1.0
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
    sort_order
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
        1.0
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
        1.0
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
    sort_order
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
        1.0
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
        2.0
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
        1.0
    )
ON CONFLICT (id) DO NOTHING;


-- =============================================================================
-- SECTION 5: LANGUAGES & PUBLICATIONS
-- =============================================================================

INSERT INTO languages (id, user_id, language, proficiency, sort_order) VALUES
    ('30000001-0000-0000-0000-000000000001', 'c0000001-0000-0000-0000-000000000001', 'English', 'native', 1.0),
    ('30000001-0000-0000-0000-000000000002', 'c0000001-0000-0000-0000-000000000001', 'Spanish', 'fluent', 2.0),
    ('30000001-0000-0000-0000-000000000003', 'c0000001-0000-0000-0000-000000000002', 'English', 'native', 1.0),
    ('30000001-0000-0000-0000-000000000004', 'c0000001-0000-0000-0000-000000000002', 'Mandarin', 'fluent', 2.0)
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
    )
ON CONFLICT (id) DO NOTHING;


-- =============================================================================
-- SECTION 7: MULTI-PROFILE APEX (CAREER PATHS)
-- =============================================================================

INSERT INTO career_paths (
    id,
    user_id,
    title,
    slug,
    summary,
    is_primary,
    is_public,
    sort_order
) VALUES
    -- Alex Morgan Profiles
    (
        'e7000001-0000-0000-0000-000000000001',
        'c0000001-0000-0000-0000-000000000001',
        'Principal Backend Systems Architect',
        'backend-architect',
        'Specializing in high-concurrency Go services, thick PostgreSQL relational modeling, distributed systems, and low-latency database tuning.',
        TRUE, -- Single Primary for Alex
        TRUE,
        1.0
    ),
    (
        'e7000001-0000-0000-0000-000000000002',
        'c0000001-0000-0000-0000-000000000001',
        'Full-Stack Engineering Lead',
        'fullstack-lead',
        'Leading cross-functional engineering teams delivering end-to-end cloud applications using SvelteKit, Go, and cloud-native infrastructure.',
        FALSE,
        TRUE,
        2.0
    ),
    -- Sarah Chen Profile
    (
        'e7000001-0000-0000-0000-000000000003',
        'c0000001-0000-0000-0000-000000000002',
        'Staff UI/UX Design Technologist',
        'design-technologist',
        'Bridging the gap between creative UI/UX design and production-grade SvelteKit/TypeScript architecture.',
        TRUE, -- Single Primary for Sarah
        TRUE,
        1.0
    )
ON CONFLICT (id) DO NOTHING;


-- =============================================================================
-- SECTION 8: ALL 11 JUNCTION RELATIONSHIPS & GRAPH CONNECTIONS
-- =============================================================================

--------------------------------------------------------------------------------
-- 8.1 PROJECTS <-> TECHNOLOGIES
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
-- 8.2 PROJECTS <-> SKILLS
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
-- 8.3 EXPERIENCES <-> TECHNOLOGIES & SKILLS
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
-- 8.4 EDUCATIONS <-> TECHNOLOGIES & SKILLS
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
-- 8.5 CERTIFICATIONS <-> TECHNOLOGIES & SKILLS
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
-- 8.6 CAREER PATHS <-> PRIORITIZED TECHNOLOGIES, SKILLS & PINNED PROJECTS
--------------------------------------------------------------------------------
-- Alex Career Path 1: Backend Systems Architect
INSERT INTO career_paths_technologies (career_path_id, technology_id, importance_weight) VALUES
    ('e7000001-0000-0000-0000-000000000001', 'a0000001-0000-0000-0000-000000000001', 10), -- Go
    ('e7000001-0000-0000-0000-000000000001', 'a0000001-0000-0000-0000-000000000020', 10), -- PostgreSQL
    ('e7000001-0000-0000-0000-000000000001', 'a0000001-0000-0000-0000-000000000021', 8),  -- Redis
    ('e7000001-0000-0000-0000-000000000001', 'a0000001-0000-0000-0000-000000000026', 8)   -- Kubernetes
ON CONFLICT (career_path_id, technology_id) DO NOTHING;

INSERT INTO career_paths_skills (career_path_id, skill_id, importance_weight) VALUES
    ('e7000001-0000-0000-0000-000000000001', 'b0000001-0000-0000-0000-000000000010', 10), -- Clean Architecture
    ('e7000001-0000-0000-0000-000000000001', 'b0000001-0000-0000-0000-000000000012', 9)   -- Microservices
ON CONFLICT (career_path_id, skill_id) DO NOTHING;

INSERT INTO career_paths_projects (career_path_id, project_id, sort_order, is_pinned) VALUES
    ('e7000001-0000-0000-0000-000000000001', 'd0000001-0000-0000-0000-000000000001', 1.0, TRUE),
    ('e7000001-0000-0000-0000-000000000001', 'd0000001-0000-0000-0000-000000000002', 2.0, TRUE)
ON CONFLICT (career_path_id, project_id) DO NOTHING;

-- Alex Career Path 2: Full-Stack Engineering Lead
INSERT INTO career_paths_technologies (career_path_id, technology_id, importance_weight) VALUES
    ('e7000001-0000-0000-0000-000000000002', 'a0000001-0000-0000-0000-000000000011', 10), -- SvelteKit
    ('e7000001-0000-0000-0000-000000000002', 'a0000001-0000-0000-0000-000000000002', 10), -- TypeScript
    ('e7000001-0000-0000-0000-000000000002', 'a0000001-0000-0000-0000-000000000001', 9)   -- Go
ON CONFLICT (career_path_id, technology_id) DO NOTHING;

INSERT INTO career_paths_skills (career_path_id, skill_id, importance_weight) VALUES
    ('e7000001-0000-0000-0000-000000000002', 'b0000001-0000-0000-0000-000000000001', 10), -- Technical Leadership
    ('e7000001-0000-0000-0000-000000000002', 'b0000001-0000-0000-0000-000000000006', 9)   -- Scrum
ON CONFLICT (career_path_id, skill_id) DO NOTHING;

INSERT INTO career_paths_projects (career_path_id, project_id, sort_order, is_pinned) VALUES
    ('e7000001-0000-0000-0000-000000000002', 'd0000001-0000-0000-0000-000000000001', 1.0, TRUE),
    ('e7000001-0000-0000-0000-000000000002', 'd0000001-0000-0000-0000-000000000004', 2.0, TRUE)
ON CONFLICT (career_path_id, project_id) DO NOTHING;

-- Sarah Career Path: Design Technologist
INSERT INTO career_paths_technologies (career_path_id, technology_id, importance_weight) VALUES
    ('e7000001-0000-0000-0000-000000000003', 'a0000001-0000-0000-0000-000000000035', 10), -- Figma
    ('e7000001-0000-0000-0000-000000000003', 'a0000001-0000-0000-0000-000000000012', 10), -- Svelte
    ('e7000001-0000-0000-0000-000000000003', 'a0000001-0000-0000-0000-000000000018', 9)   -- Tailwind CSS
ON CONFLICT (career_path_id, technology_id) DO NOTHING;

INSERT INTO career_paths_skills (career_path_id, skill_id, importance_weight) VALUES
    ('e7000001-0000-0000-0000-000000000003', 'b0000001-0000-0000-0000-000000000016', 10), -- Design Systems
    ('e7000001-0000-0000-0000-000000000003', 'b0000001-0000-0000-0000-000000000014', 10)  -- UI/UX Design
ON CONFLICT (career_path_id, skill_id) DO NOTHING;

INSERT INTO career_paths_projects (career_path_id, project_id, sort_order, is_pinned) VALUES
    ('e7000001-0000-0000-0000-000000000003', 'd0000001-0000-0000-0000-000000000006', 1.0, TRUE)
ON CONFLICT (career_path_id, project_id) DO NOTHING;
