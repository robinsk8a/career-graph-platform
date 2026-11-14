-- =============================================================================
-- MIGRATION 000001: INITIAL CAREER SCHEMA (UP)
-- Schema: career
-- Database Engine: PostgreSQL 18
-- Applied by golang-migrate (`make db-up`). Never edit a migration that has
-- been applied anywhere you care about: add a new numbered migration instead.
-- =============================================================================

-- Run the whole migration atomically: any error rolls back every statement.
BEGIN;

-- =============================================================================
-- SECTION 1: SCHEMA & EXTENSION INITIALIZATION
-- =============================================================================

CREATE SCHEMA IF NOT EXISTS career;

-- Set search path for this transaction only (reverts at COMMIT, so it cannot
-- leak into golang-migrate's own bookkeeping on the same connection)
SET LOCAL search_path TO career, public;

-- Ensure pgcrypto is available for UUID generation & cryptographic utilities
CREATE EXTENSION IF NOT EXISTS "pgcrypto";


-- =============================================================================
-- SECTION 2: CUSTOM DOMAINS (DATA TYPES & VALIDATIONS)
-- =============================================================================

-- Email domain verification rules (Format, lowercase normalization, max length)
CREATE DOMAIN email_type AS TEXT
    CONSTRAINT valid_email_format CHECK (VALUE ~* '^[A-Za-z0-9._+%-]+@[A-Za-z0-9.-]+[.][A-Za-z]+$')
    CONSTRAINT email_is_normalized CHECK (VALUE = lower(trim(VALUE)))
    CONSTRAINT email_length CHECK (char_length(VALUE) < 255);

-- Valid URL verification (http / https protocol enforcement)
CREATE DOMAIN url_type AS TEXT
    CONSTRAINT valid_url CHECK (VALUE ~* '^https?://');

-- Slug validation (Lowercase alphanumeric with hyphen separators, non-empty, no consecutive/trailing hyphens)
CREATE DOMAIN slug_type AS TEXT
    CONSTRAINT valid_slug CHECK (VALUE ~ '^[a-z0-9]+(?:-[a-z0-9]+)*$');

-- Non-empty text validation (Prevents empty strings or whitespace-only inputs)
CREATE DOMAIN valid_text_type AS TEXT
    CONSTRAINT name_not_empty CHECK (trim(VALUE) <> '');

-- Visibility level validation (Public, unlisted via token, or private/confidential)
CREATE DOMAIN visibility_type AS TEXT
    CONSTRAINT valid_visibility_level CHECK (VALUE IN ('public', 'unlisted', 'private'));


-- =============================================================================
-- SECTION 3: UTILITY FUNCTIONS & PROCEDURES
-- =============================================================================

-- Trigger function to automatically update the updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Trigger function to prevent circular references and excessive nesting in project hierarchy
CREATE OR REPLACE FUNCTION prevent_project_hierarchy_cycle()
RETURNS TRIGGER AS $$
DECLARE
    ancestor_cursor UUID := NEW.parent_id;
    traversal_depth INT := 0;
    max_depth INT := 20; -- Guardrail for maximum hierarchy depth
BEGIN
    -- Prevent direct self-reference
    IF NEW.id = NEW.parent_id THEN
        RAISE EXCEPTION 'A project cannot be its own parent (id: %).', NEW.id;
    END IF;

    -- Walk up the tree to verify NEW.id is not in the ancestor path
    WHILE ancestor_cursor IS NOT NULL LOOP
        IF ancestor_cursor = NEW.id THEN
            RAISE EXCEPTION 'Cyclic hierarchy detected: Project % is already an ancestor of %', NEW.id, NEW.parent_id;
        END IF;

        traversal_depth := traversal_depth + 1;
        IF traversal_depth > max_depth THEN
            RAISE EXCEPTION 'Maximum project nesting depth (%) exceeded.', max_depth;
        END IF;

        SELECT parent_id INTO ancestor_cursor 
        FROM projects 
        WHERE id = ancestor_cursor;
    END LOOP;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;


-- =============================================================================
-- SECTION 4: MASTER CATALOG TABLES (Independent Lookups)
-- =============================================================================

--------------------------------------------------------------------------------
-- 4.1 TECHNOLOGIES TABLE (Master Catalog)
--------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS technologies (
    -- Identification
    id                UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name              valid_text_type NOT NULL,
    slug              slug_type UNIQUE NOT NULL,

    -- Tools Categorization
    category          TEXT NOT NULL CONSTRAINT valid_tech_category CHECK (
                          category IN (
                              'language',     -- e.g. Python, TypeScript, Go
                              'framework',    -- e.g. React, Vue, Svelte, Gin
                              'database',     -- e.g. PostgreSQL, MongoDB, Redis
                              'devops_cloud', -- e.g. Docker, AWS, Kubernetes
                              'tool'          -- e.g. Git, Figma, Postman
                          )
                      ),
    description       TEXT,

    -- Media & Documentation Links
    icon_url          url_type,
    official_docs_url url_type,

    -- Audit and Debugging
    created_at        TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at        TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL
);

-- Unique Constraint (Case-insensitive)
CREATE UNIQUE INDEX IF NOT EXISTS technologies_name_unique ON technologies (lower(trim(name)));

-- Triggers for technologies
CREATE TRIGGER update_technologies_updated_at
    BEFORE UPDATE ON technologies
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();


--------------------------------------------------------------------------------
-- 4.2 SKILLS TABLE (Master Catalog)
--------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS skills (
    -- Identification
    id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name        valid_text_type NOT NULL,
    slug        slug_type UNIQUE NOT NULL,

    -- Competence Categorization
    category    TEXT NOT NULL CONSTRAINT valid_skill_category CHECK (
                    category IN (
                        'soft_skill',   -- e.g. Resilience, Leadership, Communication
                        'methodology',  -- e.g. Scrum, Kanban, TDD
                        'design',       -- e.g. UX Design, UI Design, Wireframing
                        'tool'          -- e.g. Jira, Notion
                    )
                ),
    description TEXT,

    -- Audit and Debugging
    created_at  TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at  TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL
);

-- Unique Constraint (Case-insensitive)
CREATE UNIQUE INDEX IF NOT EXISTS skills_name_unique ON skills (lower(trim(name)));

-- Triggers for skills
CREATE TRIGGER update_skills_updated_at
    BEFORE UPDATE ON skills
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();


-- =============================================================================
-- SECTION 5: USER MANAGEMENT & AUTHENTICATION
-- =============================================================================

--------------------------------------------------------------------------------
-- 5.1 USERS TABLE
--------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS users (
    -- Identification
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    username        TEXT UNIQUE NOT NULL CONSTRAINT valid_name CHECK (username ~ '^[a-z0-9_]{3,30}$'),
    email           email_type UNIQUE NOT NULL,
    avatar_url      url_type,
    full_name       valid_text_type NOT NULL,
    preferred_name  valid_text_type,

    -- Dynamic Social / Contact Links (e.g. {"github": "...", "linkedin": "..."})
    social_links    JSONB DEFAULT '{}'::jsonb NOT NULL,

    -- Authentication Data
    password_hash   TEXT,
    auth_provider   TEXT DEFAULT 'local' NOT NULL CONSTRAINT valid_provider CHECK (
                        auth_provider IN ('local', 'google', 'github', 'linkedin')
                    ),
    provider_id     TEXT,

    -- Account State
    is_active       BOOLEAN DEFAULT TRUE NOT NULL,

    -- Audit and Debugging
    created_at      TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at      TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,

    -- Authentication Integrity Shields
    CONSTRAINT valid_auth_credentials CHECK (
        (auth_provider = 'local' AND password_hash IS NOT NULL) OR
        (auth_provider <> 'local' AND provider_id IS NOT NULL)
    )
);

-- Triggers for users
CREATE TRIGGER update_users_updated_at
    BEFORE UPDATE ON users
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();


-- =============================================================================
-- SECTION 6: USER PROFILE SECTIONS (One-to-Many with Users)
-- =============================================================================

--------------------------------------------------------------------------------
-- 6.1 EXPERIENCES TABLE (Work History)
--------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS experiences (
    id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id     UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    company     valid_text_type NOT NULL,
    role        valid_text_type NOT NULL,
    description TEXT,
    start_date  DATE NOT NULL,
    end_date    DATE,
    is_current  BOOLEAN DEFAULT FALSE NOT NULL,
    sort_order  DOUBLE PRECISION NOT NULL DEFAULT 0.0,
    created_at  TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at  TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,

    CONSTRAINT valid_dates CHECK (end_date IS NULL OR start_date <= end_date),
    CONSTRAINT valid_current_status CHECK (
        (is_current = TRUE AND end_date IS NULL) OR (is_current = FALSE)
    )
);

CREATE INDEX IF NOT EXISTS experiences_user_sort_idx ON experiences(user_id, sort_order ASC);

CREATE TRIGGER update_experiences_updated_at
    BEFORE UPDATE ON experiences
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();


--------------------------------------------------------------------------------
-- 6.2 EDUCATIONS TABLE (Academic Background)
--------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS educations (
    id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id        UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    institution    valid_text_type NOT NULL,
    degree         valid_text_type NOT NULL,
    field_of_study valid_text_type,
    start_date     DATE NOT NULL,
    end_date       DATE,
    is_current     BOOLEAN DEFAULT FALSE NOT NULL,
    description    TEXT,
    sort_order     DOUBLE PRECISION NOT NULL DEFAULT 0.0,
    created_at     TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at     TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,

    CONSTRAINT valid_dates CHECK (end_date IS NULL OR start_date <= end_date),
    CONSTRAINT valid_current_status CHECK (
        (is_current = TRUE AND end_date IS NULL) OR (is_current = FALSE)
    )
);

CREATE INDEX IF NOT EXISTS educations_user_sort_idx ON educations(user_id, sort_order ASC);

CREATE TRIGGER update_educations_updated_at
    BEFORE UPDATE ON educations
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();


--------------------------------------------------------------------------------
-- 6.3 PROJECTS TABLE (Portfolio Work & Hierarchical Compound Systems)
--------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS projects (
    -- Identification & Relationships
    id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id      UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    parent_id    UUID REFERENCES projects(id) ON DELETE CASCADE,

    -- Project Data
    title        valid_text_type NOT NULL,
    description  TEXT,
    start_date   DATE NOT NULL,
    end_date     DATE,
    is_current   BOOLEAN DEFAULT FALSE NOT NULL,

    -- Hierarchy & Display Configuration
    project_type     TEXT NOT NULL DEFAULT 'component'
                     CONSTRAINT valid_project_type CHECK (project_type IN ('system', 'component', 'milestone')),
    display_mode     TEXT NOT NULL DEFAULT 'public_standalone'
                     CONSTRAINT valid_display_mode CHECK (display_mode IN ('public_standalone', 'nested_only', 'archived')),
    visibility_level visibility_type NOT NULL DEFAULT 'public',

    -- Display Order (Fractional Indexing for Drag & Drop) & Dynamic Raw Data
    sort_order   DOUBLE PRECISION NOT NULL DEFAULT 0.0,
    custom_data  JSONB DEFAULT '{}'::jsonb NOT NULL,

    -- Audit and Debugging
    created_at   TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at   TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,

    -- Business Logic Shields
    CONSTRAINT valid_dates CHECK (end_date IS NULL OR start_date <= end_date),
    CONSTRAINT valid_current_status CHECK (
        (is_current = TRUE AND end_date IS NULL) OR (is_current = FALSE)
    )
);

-- Performance & Hierarchy Indexes
CREATE INDEX IF NOT EXISTS projects_user_sort_idx ON projects(user_id, sort_order ASC);
CREATE INDEX IF NOT EXISTS projects_parent_sort_idx ON projects(parent_id, sort_order ASC);
CREATE INDEX IF NOT EXISTS projects_root_feed_idx ON projects(user_id, sort_order ASC) 
    WHERE parent_id IS NULL AND display_mode = 'public_standalone';

-- Triggers for projects
CREATE TRIGGER update_projects_updated_at
    BEFORE UPDATE ON projects
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER check_project_hierarchy_cycle
    BEFORE INSERT OR UPDATE OF parent_id ON projects
    FOR EACH ROW
    WHEN (NEW.parent_id IS NOT NULL)
    EXECUTE FUNCTION prevent_project_hierarchy_cycle();


--------------------------------------------------------------------------------
-- 6.4 CERTIFICATIONS TABLE (Licenses & Credentials)
--------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS certifications (
    id                   UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id              UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    name                 valid_text_type NOT NULL,
    issuing_organization valid_text_type NOT NULL,
    credential_url       url_type,
    issue_date           DATE NOT NULL,
    expiration_date      DATE,
    is_current           BOOLEAN DEFAULT TRUE NOT NULL,
    description          TEXT,
    sort_order           DOUBLE PRECISION NOT NULL DEFAULT 0.0,
    created_at           TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at           TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,

    CONSTRAINT valid_dates CHECK (expiration_date IS NULL OR issue_date <= expiration_date)
);

CREATE INDEX IF NOT EXISTS certifications_user_sort_idx ON certifications(user_id, sort_order ASC);

-- Prevent duplicate certification entries for the same user and organization
CREATE UNIQUE INDEX IF NOT EXISTS certifications_user_name_org_unique 
ON certifications (user_id, lower(trim(name)), lower(trim(issuing_organization)));

CREATE TRIGGER update_certifications_updated_at
    BEFORE UPDATE ON certifications
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();


--------------------------------------------------------------------------------
-- 6.5 PUBLICATIONS TABLE (Papers, Articles, Patents)
--------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS publications (
    id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id          UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    title            valid_text_type NOT NULL,
    publication_type TEXT NOT NULL,
    publication_date DATE NOT NULL,
    url              url_type,
    description      TEXT,
    visibility_level visibility_type NOT NULL DEFAULT 'public',
    sort_order       DOUBLE PRECISION NOT NULL DEFAULT 0.0,
    created_at       TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at       TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,

    CONSTRAINT valid_publication_type CHECK (
        publication_type IN (
            'article',
            'book',
            'blog_post',
            'patent',
            'whitepaper'
        )
    )
);

CREATE INDEX IF NOT EXISTS publications_user_sort_idx ON publications(user_id, sort_order ASC);

CREATE TRIGGER update_publications_updated_at
    BEFORE UPDATE ON publications
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();


--------------------------------------------------------------------------------
-- 6.6 LANGUAGES TABLE (Language Proficiencies)
--------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS languages (
    id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id     UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    language    valid_text_type NOT NULL,
    proficiency TEXT NOT NULL,
    sort_order  DOUBLE PRECISION NOT NULL DEFAULT 0.0,
    created_at  TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at  TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,

    CONSTRAINT valid_proficiency CHECK (
        proficiency IN (
            'native',
            'fluent',
            'advanced',
            'intermediate',
            'beginner'
        )
    )
);

CREATE INDEX IF NOT EXISTS languages_user_sort_idx ON languages(user_id, sort_order ASC);

-- Prevent duplicate language entries for the same user
CREATE UNIQUE INDEX IF NOT EXISTS languages_user_language_unique 
ON languages (user_id, lower(trim(language)));

CREATE TRIGGER update_languages_updated_at
    BEFORE UPDATE ON languages
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();


--------------------------------------------------------------------------------
-- 6.7 PROFESSIONAL PILLARS TABLE (Modular Competency Building Blocks)
--------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS professional_pillars (
    id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id          UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    title            valid_text_type NOT NULL, -- e.g. 'Design Engineering (UI/UX + Frontend)'
    slug             slug_type NOT NULL,       -- e.g. 'design-engineering'
    summary          TEXT,
    visibility_level visibility_type NOT NULL DEFAULT 'public',
    sort_order       DOUBLE PRECISION NOT NULL DEFAULT 0.0,
    created_at       TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at       TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,

    -- A user cannot have duplicate pillar slugs (e.g. two '/design-engineering' urls)
    CONSTRAINT unique_user_pillar_slug UNIQUE (user_id, slug)
);

CREATE INDEX IF NOT EXISTS professional_pillars_user_sort_idx ON professional_pillars(user_id, sort_order ASC);

CREATE TRIGGER update_professional_pillars_updated_at
    BEFORE UPDATE ON professional_pillars
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();


--------------------------------------------------------------------------------
-- 6.8 MASTER CAREER PATHS TABLE (Composable Multi-Pillar Apex Profiles)
--------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS master_career_paths (
    id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id          UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    title            valid_text_type NOT NULL, -- e.g. 'Hybrid Systems & Product Engineer'
    slug             slug_type NOT NULL,       -- e.g. 'hybrid-systems-product-engineer'
    headline         valid_text_type,          -- e.g. 'Bridging distributed backend systems with high-craft product design'
    summary          TEXT,
    is_primary       BOOLEAN DEFAULT FALSE NOT NULL,
    visibility_level visibility_type NOT NULL DEFAULT 'public',
    share_token      UUID DEFAULT gen_random_uuid() NOT NULL, -- For private unlisted recruiter sharing
    sort_order       DOUBLE PRECISION NOT NULL DEFAULT 0.0,
    created_at       TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at       TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,

    -- A user cannot have duplicate master career path slugs
    CONSTRAINT unique_user_master_career_path_slug UNIQUE (user_id, slug)
);

CREATE INDEX IF NOT EXISTS master_career_paths_user_sort_idx ON master_career_paths(user_id, sort_order ASC);
CREATE INDEX IF NOT EXISTS idx_master_career_paths_share_token ON master_career_paths(share_token);

-- Guarantees that a user can have at most one primary master career path profile
CREATE UNIQUE INDEX IF NOT EXISTS unique_primary_master_career_path_per_user 
ON master_career_paths (user_id) 
WHERE is_primary = TRUE;

CREATE TRIGGER update_master_career_paths_updated_at
    BEFORE UPDATE ON master_career_paths
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();


-- =============================================================================
-- SECTION 7: RELATIONSHIP & JUNCTION TABLES (Many-to-Many)
-- =============================================================================

--------------------------------------------------------------------------------
-- 7.1 EXPERIENCE <-> TECHNOLOGIES JUNCTION TABLE
--------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS experiences_technologies (
    experience_id          UUID NOT NULL REFERENCES experiences(id) ON DELETE CASCADE,
    technology_id          UUID NOT NULL REFERENCES technologies(id) ON DELETE CASCADE,

    -- Algorithmic Weight: Usage relevance (1-10 scale)
    tech_relevance_weight  INT NOT NULL DEFAULT 5
                           CONSTRAINT valid_exp_tech_weight CHECK (tech_relevance_weight BETWEEN 1 AND 10),

    -- Tech Mastery Level (1-5 scale)
    tech_mastery_level     INT
                           CONSTRAINT valid_exp_tech_mastery_level CHECK (tech_mastery_level BETWEEN 1 AND 5),

    -- Audit and Debugging
    created_at             TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at             TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,

    PRIMARY KEY (experience_id, technology_id)
);

CREATE INDEX IF NOT EXISTS idx_experiences_technologies_tech_id 
ON experiences_technologies (technology_id);

CREATE TRIGGER update_experiences_technologies_updated_at
    BEFORE UPDATE ON experiences_technologies
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();


--------------------------------------------------------------------------------
-- 7.2 EXPERIENCE <-> SKILLS JUNCTION TABLE
--------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS experiences_skills (
    experience_id          UUID NOT NULL REFERENCES experiences(id) ON DELETE CASCADE,
    skill_id               UUID NOT NULL REFERENCES skills(id) ON DELETE CASCADE,

    -- Algorithmic Weight: Skill relevance (1-10 scale)
    skill_relevance_weight INT NOT NULL DEFAULT 5
                           CONSTRAINT valid_exp_skill_weight CHECK (skill_relevance_weight BETWEEN 1 AND 10),

    -- Skill Mastery Level (1-5 scale)
    skill_mastery_level    INT
                           CONSTRAINT valid_exp_skill_mastery_level CHECK (skill_mastery_level BETWEEN 1 AND 5),

    -- Audit and Debugging
    created_at             TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at             TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,

    PRIMARY KEY (experience_id, skill_id)
);

CREATE INDEX IF NOT EXISTS idx_experiences_skills_skill_id 
ON experiences_skills (skill_id);

CREATE TRIGGER update_experiences_skills_updated_at
    BEFORE UPDATE ON experiences_skills
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();


--------------------------------------------------------------------------------
-- 7.3 PROJECT <-> TECHNOLOGIES JUNCTION TABLE
--------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS projects_technologies (
    project_id             UUID NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
    technology_id          UUID NOT NULL REFERENCES technologies(id) ON DELETE CASCADE,

    -- Algorithmic Weight: Usage relevance (1-10 scale)
    tech_relevance_weight  INT NOT NULL DEFAULT 5
                           CONSTRAINT valid_tech_weight CHECK (tech_relevance_weight BETWEEN 1 AND 10),

    -- Tech Mastery Level (1-5 scale)
    tech_mastery_level     INT
                           CONSTRAINT valid_tech_mastery_level CHECK (tech_mastery_level BETWEEN 1 AND 5),

    -- Contextual Local Top N (1 to 5, NULL for non-featured)
    tech_feature_rank      INT
                           CONSTRAINT valid_tech_feature_rank CHECK (tech_feature_rank BETWEEN 1 AND 5),

    -- Audit and Debugging
    created_at             TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at             TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,

    PRIMARY KEY (project_id, technology_id)
);

-- Partial Unique Index: Guarantees at most one item per rank per project
CREATE UNIQUE INDEX IF NOT EXISTS unique_tech_rank_per_project 
ON projects_technologies (project_id, tech_feature_rank) 
WHERE tech_feature_rank IS NOT NULL;

-- Reverse Index: Speeds up reverse lookups and CASCADE deletions
CREATE INDEX IF NOT EXISTS idx_projects_technologies_tech_id 
ON projects_technologies (technology_id);

CREATE TRIGGER update_projects_technologies_updated_at
    BEFORE UPDATE ON projects_technologies
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();


--------------------------------------------------------------------------------
-- 7.4 PROJECT <-> SKILLS JUNCTION TABLE
--------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS projects_skills (
    project_id             UUID NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
    skill_id               UUID NOT NULL REFERENCES skills(id) ON DELETE CASCADE,

    -- Algorithmic Weight: Skill relevance (1-10 scale)
    skill_relevance_weight INT NOT NULL DEFAULT 5
                           CONSTRAINT valid_skill_weight CHECK (skill_relevance_weight BETWEEN 1 AND 10),

    -- Skill Mastery Level (1-5 scale)
    skill_mastery_level    INT
                           CONSTRAINT valid_skill_mastery_level CHECK (skill_mastery_level BETWEEN 1 AND 5),

    -- Contextual Local Top N (1 to 5, NULL for non-featured)
    skill_feature_rank     INT
                           CONSTRAINT valid_skill_feature_rank CHECK (skill_feature_rank BETWEEN 1 AND 5),

    -- Audit and Debugging
    created_at             TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at             TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,

    PRIMARY KEY (project_id, skill_id)
);

-- Partial Unique Index: Guarantees at most one item per rank per project
CREATE UNIQUE INDEX IF NOT EXISTS unique_skill_rank_per_project 
ON projects_skills (project_id, skill_feature_rank) 
WHERE skill_feature_rank IS NOT NULL;

-- Reverse Index: Speeds up reverse lookups and CASCADE deletions
CREATE INDEX IF NOT EXISTS idx_projects_skills_skill_id 
ON projects_skills (skill_id);

CREATE TRIGGER update_projects_skills_updated_at
    BEFORE UPDATE ON projects_skills
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();


--------------------------------------------------------------------------------
-- 7.5 MASTER CAREER PATH <-> PROFESSIONAL PILLARS COMPOSABLE JUNCTION (M:N)
--------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS master_paths_pillars (
    master_career_path_id  UUID NOT NULL REFERENCES master_career_paths(id) ON DELETE CASCADE,
    pillar_id              UUID NOT NULL REFERENCES professional_pillars(id) ON DELETE CASCADE,

    -- Relative emphasis of this pillar within the master career path (1-10 scale)
    emphasis_weight        INT NOT NULL DEFAULT 5
                           CONSTRAINT valid_master_pillar_emphasis CHECK (emphasis_weight BETWEEN 1 AND 10),

    -- Display ordering within the hybrid profile
    sort_order             DOUBLE PRECISION NOT NULL DEFAULT 0.0,

    -- Audit and Debugging
    created_at             TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at             TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,

    PRIMARY KEY (master_career_path_id, pillar_id)
);

CREATE INDEX IF NOT EXISTS idx_master_paths_pillars_pillar_id 
ON master_paths_pillars (pillar_id);

CREATE TRIGGER update_master_paths_pillars_updated_at
    BEFORE UPDATE ON master_paths_pillars
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();


--------------------------------------------------------------------------------
-- 7.6 PROFESSIONAL PILLAR <-> TECHNOLOGIES JUNCTION TABLE
--------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS pillars_technologies (
    pillar_id              UUID NOT NULL REFERENCES professional_pillars(id) ON DELETE CASCADE,
    technology_id          UUID NOT NULL REFERENCES technologies(id) ON DELETE CASCADE,

    -- Target importance of this technology for this pillar (1-10 scale)
    importance_weight      INT NOT NULL DEFAULT 5
                           CONSTRAINT valid_pillar_tech_weight CHECK (importance_weight BETWEEN 1 AND 10),

    -- Audit and Debugging
    created_at             TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at             TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,

    PRIMARY KEY (pillar_id, technology_id)
);

CREATE INDEX IF NOT EXISTS idx_pillars_technologies_tech_id 
ON pillars_technologies (technology_id);

CREATE TRIGGER update_pillars_technologies_updated_at
    BEFORE UPDATE ON pillars_technologies
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();


--------------------------------------------------------------------------------
-- 7.7 PROFESSIONAL PILLAR <-> SKILLS JUNCTION TABLE
--------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS pillars_skills (
    pillar_id              UUID NOT NULL REFERENCES professional_pillars(id) ON DELETE CASCADE,
    skill_id               UUID NOT NULL REFERENCES skills(id) ON DELETE CASCADE,

    -- Target importance of this skill for this pillar (1-10 scale)
    importance_weight      INT NOT NULL DEFAULT 5
                           CONSTRAINT valid_pillar_skill_weight CHECK (importance_weight BETWEEN 1 AND 10),

    -- Audit and Debugging
    created_at             TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at             TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,

    PRIMARY KEY (pillar_id, skill_id)
);

CREATE INDEX IF NOT EXISTS idx_pillars_skills_skill_id 
ON pillars_skills (skill_id);

CREATE TRIGGER update_pillars_skills_updated_at
    BEFORE UPDATE ON pillars_skills
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();


--------------------------------------------------------------------------------
-- 7.8 PROFESSIONAL PILLAR <-> PROJECTS HIGHLIGHTED/PINNED JUNCTION TABLE
--------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS pillars_projects (
    pillar_id              UUID NOT NULL REFERENCES professional_pillars(id) ON DELETE CASCADE,
    project_id             UUID NOT NULL REFERENCES projects(id) ON DELETE CASCADE,

    -- Specific ordering & pinning for this competency pillar
    sort_order             DOUBLE PRECISION NOT NULL DEFAULT 0.0,
    is_pinned              BOOLEAN DEFAULT FALSE NOT NULL,

    -- Relevance of project evidence to this specific pillar (1-10 scale)
    relevance_weight       INT NOT NULL DEFAULT 5
                           CONSTRAINT valid_pillar_project_relevance CHECK (relevance_weight BETWEEN 1 AND 10),

    -- Audit and Debugging
    created_at             TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at             TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,

    PRIMARY KEY (pillar_id, project_id)
);

CREATE INDEX IF NOT EXISTS idx_pillars_projects_project_id 
ON pillars_projects (project_id);

CREATE TRIGGER update_pillars_projects_updated_at
    BEFORE UPDATE ON pillars_projects
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();


--------------------------------------------------------------------------------
-- 7.9 EDUCATION <-> TECHNOLOGIES JUNCTION TABLE
--------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS educations_technologies (
    education_id           UUID NOT NULL REFERENCES educations(id) ON DELETE CASCADE,
    technology_id          UUID NOT NULL REFERENCES technologies(id) ON DELETE CASCADE,

    -- Relevance Weight (1-10 scale)
    tech_relevance_weight  INT NOT NULL DEFAULT 5
                           CONSTRAINT valid_edu_tech_weight CHECK (tech_relevance_weight BETWEEN 1 AND 10),

    -- Audit and Debugging
    created_at             TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at             TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,

    PRIMARY KEY (education_id, technology_id)
);

CREATE INDEX IF NOT EXISTS idx_educations_technologies_tech_id 
ON educations_technologies (technology_id);

CREATE TRIGGER update_educations_technologies_updated_at
    BEFORE UPDATE ON educations_technologies
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();


--------------------------------------------------------------------------------
-- 7.10 EDUCATION <-> SKILLS JUNCTION TABLE
--------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS educations_skills (
    education_id           UUID NOT NULL REFERENCES educations(id) ON DELETE CASCADE,
    skill_id               UUID NOT NULL REFERENCES skills(id) ON DELETE CASCADE,

    -- Relevance Weight (1-10 scale)
    skill_relevance_weight INT NOT NULL DEFAULT 5
                           CONSTRAINT valid_edu_skill_weight CHECK (skill_relevance_weight BETWEEN 1 AND 10),

    -- Audit and Debugging
    created_at             TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at             TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,

    PRIMARY KEY (education_id, skill_id)
);

CREATE INDEX IF NOT EXISTS idx_educations_skills_skill_id 
ON educations_skills (skill_id);

CREATE TRIGGER update_educations_skills_updated_at
    BEFORE UPDATE ON educations_skills
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();


--------------------------------------------------------------------------------
-- 7.11 CERTIFICATION <-> TECHNOLOGIES JUNCTION TABLE
--------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS certifications_technologies (
    certification_id       UUID NOT NULL REFERENCES certifications(id) ON DELETE CASCADE,
    technology_id          UUID NOT NULL REFERENCES technologies(id) ON DELETE CASCADE,

    -- Relevance Weight (1-10 scale)
    tech_relevance_weight  INT NOT NULL DEFAULT 5
                           CONSTRAINT valid_cert_tech_weight CHECK (tech_relevance_weight BETWEEN 1 AND 10),

    -- Audit and Debugging
    created_at             TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at             TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,

    PRIMARY KEY (certification_id, technology_id)
);

CREATE INDEX IF NOT EXISTS idx_certifications_technologies_tech_id 
ON certifications_technologies (technology_id);

CREATE TRIGGER update_certifications_technologies_updated_at
    BEFORE UPDATE ON certifications_technologies
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();


--------------------------------------------------------------------------------
-- 7.12 CERTIFICATION <-> SKILLS JUNCTION TABLE
--------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS certifications_skills (
    certification_id       UUID NOT NULL REFERENCES certifications(id) ON DELETE CASCADE,
    skill_id               UUID NOT NULL REFERENCES skills(id) ON DELETE CASCADE,

    -- Relevance Weight (1-10 scale)
    skill_relevance_weight INT NOT NULL DEFAULT 5
                           CONSTRAINT valid_cert_skill_weight CHECK (skill_relevance_weight BETWEEN 1 AND 10),

    -- Audit and Debugging
    created_at             TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at             TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,

    PRIMARY KEY (certification_id, skill_id)
);

CREATE INDEX IF NOT EXISTS idx_certifications_skills_skill_id 
ON certifications_skills (skill_id);

CREATE TRIGGER update_certifications_skills_updated_at
    BEFORE UPDATE ON certifications_skills
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

COMMIT;
