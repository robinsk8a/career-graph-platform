-- =============================================================================
-- CAREER DATABASE: QUERY FIXES & AUDIENCE PRIVACY TEST SUITE
-- Target Engine: PostgreSQL 18
-- Description: Regression tests for the query files (issues 1-3 and 6 in the
--              Match System Tech Spec, and visibility model B):
--              career_path_scoring.sql
--                - project counts only count projects using the item
--                - unrated mastery (NULL) counts as neutral 3 and is reported
--                - pillar radar only scores the pillar's own technologies
--                - share_token is returned to the owner only
--                - a share token opens only its own path (public/unlisted,
--                  active user); inactive users are hidden outside owner
--              project_tree.sql, tech_skill_rollups.sql
--                - a node the audience cannot see cuts off its whole branch
--              Every privacy rule is checked for all three audiences:
--                owner  -> everything
--                shared -> public + unlisted (share link)
--                public -> public only
--
-- Uses its own fixture inside a transaction that is rolled back, so it does
-- not depend on (or change) the demo seeds.
--
-- NOTE: the pg_temp functions below mirror the query files, with the psql
-- variables (:audience, :pillar_id, ...) turned into function parameters.
-- If a query file changes, update its mirror here.
--
-- Scoring fixture (pillar "Backend Fixture", path emphasis 5, both public):
--   Pillar technologies: Go (importance 10), TypeScript (4), SQL (6)
--   Pillar skills:       Technical Leadership (importance 8)
--   P1 public  : Go 9x5, CSS3 5x2, Figma 5x1, Technical Leadership 7xNULL
--   P2 public  : TypeScript 8xNULL
--   P3 public  : CSS3 6x3, Problem Solving 6x4   (not linked to the pillar)
--   P4 private : Go 10x5
--   P6 unlisted: Go 6x4
--   Pillar projects: P1, P2, P4, P6
--   Hidden pillar "Secret Pillar" (private): Go (importance 10)
--
-- Tree fixture:
--   T1 public  (root, Node.js)
--   |- T2 public   (Python)
--   |- T6 unlisted (Svelte)
--   `- T3 private  (Docker)
--      `- T4 public (Rust)     <- visible node under a hidden parent
--   T5 private (root, Bash)
-- =============================================================================

SET search_path TO career, public;

BEGIN;

-- -----------------------------------------------------------------------------
-- FIXTURE
-- -----------------------------------------------------------------------------
INSERT INTO users (id, username, email, full_name, password_hash) VALUES
    ('f0000000-0000-0000-0000-000000000001', 'scoring_fixture', 'scoring.fixture@example.com', 'Scoring Fixture', 'not-a-real-hash');

INSERT INTO projects (id, user_id, title, start_date, visibility_level) VALUES
    ('f1000000-0000-0000-0000-000000000001', 'f0000000-0000-0000-0000-000000000001', 'Fixture P1', '2024-01-01', 'public'),
    ('f1000000-0000-0000-0000-000000000002', 'f0000000-0000-0000-0000-000000000001', 'Fixture P2', '2024-02-01', 'public'),
    ('f1000000-0000-0000-0000-000000000003', 'f0000000-0000-0000-0000-000000000001', 'Fixture P3', '2024-03-01', 'public'),
    ('f1000000-0000-0000-0000-000000000004', 'f0000000-0000-0000-0000-000000000001', 'Fixture P4', '2024-04-01', 'private'),
    ('f1000000-0000-0000-0000-000000000006', 'f0000000-0000-0000-0000-000000000001', 'Fixture P6', '2024-06-01', 'unlisted');

INSERT INTO projects_technologies (project_id, technology_id, tech_relevance_weight, tech_mastery_level) VALUES
    ('f1000000-0000-0000-0000-000000000001', 'a0000001-0000-0000-0000-000000000001', 9, 5),     -- P1 Go
    ('f1000000-0000-0000-0000-000000000001', 'a0000001-0000-0000-0000-000000000009', 5, 2),     -- P1 CSS3
    ('f1000000-0000-0000-0000-000000000001', 'a0000001-0000-0000-0000-000000000035', 5, 1),     -- P1 Figma
    ('f1000000-0000-0000-0000-000000000002', 'a0000001-0000-0000-0000-000000000002', 8, NULL),  -- P2 TypeScript (unrated)
    ('f1000000-0000-0000-0000-000000000003', 'a0000001-0000-0000-0000-000000000009', 6, 3),     -- P3 CSS3
    ('f1000000-0000-0000-0000-000000000004', 'a0000001-0000-0000-0000-000000000001', 10, 5),    -- P4 Go (private)
    ('f1000000-0000-0000-0000-000000000006', 'a0000001-0000-0000-0000-000000000001', 6, 4);     -- P6 Go (unlisted)

INSERT INTO projects_skills (project_id, skill_id, skill_relevance_weight, skill_mastery_level) VALUES
    ('f1000000-0000-0000-0000-000000000001', 'b0000001-0000-0000-0000-000000000001', 7, NULL),  -- P1 Technical Leadership (unrated)
    ('f1000000-0000-0000-0000-000000000003', 'b0000001-0000-0000-0000-000000000003', 6, 4);     -- P3 Problem Solving

INSERT INTO professional_pillars (id, user_id, title, slug, visibility_level) VALUES
    ('f2000000-0000-0000-0000-000000000001', 'f0000000-0000-0000-0000-000000000001', 'Backend Fixture', 'backend-fixture', 'public'),
    ('f2000000-0000-0000-0000-000000000002', 'f0000000-0000-0000-0000-000000000001', 'Secret Pillar', 'secret-pillar', 'private');

INSERT INTO pillars_technologies (pillar_id, technology_id, importance_weight) VALUES
    ('f2000000-0000-0000-0000-000000000001', 'a0000001-0000-0000-0000-000000000001', 10),  -- Go
    ('f2000000-0000-0000-0000-000000000001', 'a0000001-0000-0000-0000-000000000002', 4),   -- TypeScript
    ('f2000000-0000-0000-0000-000000000001', 'a0000001-0000-0000-0000-000000000004', 6),   -- SQL (no evidence)
    ('f2000000-0000-0000-0000-000000000002', 'a0000001-0000-0000-0000-000000000001', 10);  -- Secret Pillar: Go

INSERT INTO pillars_skills (pillar_id, skill_id, importance_weight) VALUES
    ('f2000000-0000-0000-0000-000000000001', 'b0000001-0000-0000-0000-000000000001', 8);   -- Technical Leadership

INSERT INTO pillars_projects (user_id, pillar_id, project_id) VALUES
    ('f0000000-0000-0000-0000-000000000001', 'f2000000-0000-0000-0000-000000000001', 'f1000000-0000-0000-0000-000000000001'),
    ('f0000000-0000-0000-0000-000000000001', 'f2000000-0000-0000-0000-000000000001', 'f1000000-0000-0000-0000-000000000002'),
    ('f0000000-0000-0000-0000-000000000001', 'f2000000-0000-0000-0000-000000000001', 'f1000000-0000-0000-0000-000000000004'),
    ('f0000000-0000-0000-0000-000000000001', 'f2000000-0000-0000-0000-000000000001', 'f1000000-0000-0000-0000-000000000006');

INSERT INTO master_career_paths (id, user_id, title, slug, is_primary, visibility_level) VALUES
    ('f3000000-0000-0000-0000-000000000001', 'f0000000-0000-0000-0000-000000000001', 'Fixture Path', 'fixture-path', TRUE, 'public');

INSERT INTO master_paths_pillars (user_id, master_career_path_id, pillar_id, emphasis_weight) VALUES
    ('f0000000-0000-0000-0000-000000000001', 'f3000000-0000-0000-0000-000000000001', 'f2000000-0000-0000-0000-000000000001', 5),
    ('f0000000-0000-0000-0000-000000000001', 'f3000000-0000-0000-0000-000000000001', 'f2000000-0000-0000-0000-000000000002', 5);

-- Share-scope fixture: path B (not primary, unlisted) with its own unlisted
-- pillar, path C (private), and an inactive user with a public primary path.
INSERT INTO professional_pillars (id, user_id, title, slug, visibility_level) VALUES
    ('f2000000-0000-0000-0000-000000000003', 'f0000000-0000-0000-0000-000000000001', 'Path B Pillar', 'path-b-pillar', 'unlisted');

INSERT INTO master_career_paths (id, user_id, title, slug, is_primary, visibility_level) VALUES
    ('f3000000-0000-0000-0000-000000000002', 'f0000000-0000-0000-0000-000000000001', 'Fixture Path B', 'fixture-path-b', FALSE, 'unlisted'),
    ('f3000000-0000-0000-0000-000000000003', 'f0000000-0000-0000-0000-000000000001', 'Fixture Path C', 'fixture-path-c', FALSE, 'private');

INSERT INTO master_paths_pillars (user_id, master_career_path_id, pillar_id, emphasis_weight) VALUES
    ('f0000000-0000-0000-0000-000000000001', 'f3000000-0000-0000-0000-000000000002', 'f2000000-0000-0000-0000-000000000003', 5),
    ('f0000000-0000-0000-0000-000000000001', 'f3000000-0000-0000-0000-000000000003', 'f2000000-0000-0000-0000-000000000001', 5);

INSERT INTO users (id, username, email, full_name, password_hash, is_active) VALUES
    ('f0000000-0000-0000-0000-000000000002', 'inactive_fixture', 'inactive.fixture@example.com', 'Inactive Fixture', 'not-a-real-hash', FALSE);

INSERT INTO master_career_paths (id, user_id, title, slug, is_primary, visibility_level) VALUES
    ('f3000000-0000-0000-0000-000000000004', 'f0000000-0000-0000-0000-000000000002', 'Inactive Path', 'inactive-path', TRUE, 'public');

INSERT INTO projects (id, user_id, parent_id, title, start_date, visibility_level, project_type) VALUES
    ('f4000000-0000-0000-0000-000000000001', 'f0000000-0000-0000-0000-000000000001', NULL, 'Tree T1 Public Root', '2025-01-01', 'public', 'system'),
    ('f4000000-0000-0000-0000-000000000005', 'f0000000-0000-0000-0000-000000000001', NULL, 'Tree T5 Private Root', '2025-01-01', 'private', 'system');
INSERT INTO projects (id, user_id, parent_id, title, start_date, visibility_level, project_type) VALUES
    ('f4000000-0000-0000-0000-000000000002', 'f0000000-0000-0000-0000-000000000001', 'f4000000-0000-0000-0000-000000000001', 'Tree T2 Public Child', '2025-01-01', 'public', 'component'),
    ('f4000000-0000-0000-0000-000000000006', 'f0000000-0000-0000-0000-000000000001', 'f4000000-0000-0000-0000-000000000001', 'Tree T6 Unlisted Child', '2025-01-01', 'unlisted', 'component'),
    ('f4000000-0000-0000-0000-000000000003', 'f0000000-0000-0000-0000-000000000001', 'f4000000-0000-0000-0000-000000000001', 'Tree T3 Secret Component', '2025-01-01', 'private', 'component');
INSERT INTO projects (id, user_id, parent_id, title, start_date, visibility_level, project_type) VALUES
    ('f4000000-0000-0000-0000-000000000004', 'f0000000-0000-0000-0000-000000000001', 'f4000000-0000-0000-0000-000000000003', 'Tree T4 Public Grandchild', '2025-01-01', 'public', 'milestone');

INSERT INTO projects_technologies (project_id, technology_id, tech_relevance_weight, tech_mastery_level) VALUES
    ('f4000000-0000-0000-0000-000000000001', 'a0000001-0000-0000-0000-000000000019', 8, 4),  -- T1 Node.js
    ('f4000000-0000-0000-0000-000000000002', 'a0000001-0000-0000-0000-000000000003', 7, 3),  -- T2 Python
    ('f4000000-0000-0000-0000-000000000006', 'a0000001-0000-0000-0000-000000000012', 7, 4),  -- T6 Svelte (unlisted)
    ('f4000000-0000-0000-0000-000000000003', 'a0000001-0000-0000-0000-000000000025', 9, 4),  -- T3 Docker (private)
    ('f4000000-0000-0000-0000-000000000004', 'a0000001-0000-0000-0000-000000000005', 6, 2),  -- T4 Rust (under private)
    ('f4000000-0000-0000-0000-000000000005', 'a0000001-0000-0000-0000-000000000010', 5, 3);  -- T5 Bash (private root)

-- -----------------------------------------------------------------------------
-- MIRRORS OF THE QUERY FILES (temporary functions, dropped by the ROLLBACK)
-- -----------------------------------------------------------------------------

-- career_path_scoring.sql, recipe 1
CREATE FUNCTION pg_temp.recipe1(aud TEXT, v_pillar_id UUID)
RETURNS TABLE (slug TEXT, total_evidence_score BIGINT, supporting_projects_count BIGINT, unrated_evidence_count BIGINT)
LANGUAGE sql AS $$
    SELECT
        t.slug,
        COALESCE(SUM(pt.tech_relevance_weight * COALESCE(pt.tech_mastery_level, 3)), 0),
        COUNT(DISTINCT pt.project_id),
        COUNT(pt.project_id) FILTER (WHERE pt.tech_mastery_level IS NULL)
    FROM career.professional_pillars pp
    JOIN career.pillars_technologies ptbl ON ptbl.pillar_id = pp.id
    JOIN career.technologies t ON ptbl.technology_id = t.id
    LEFT JOIN (
        career.projects_technologies pt
        JOIN career.projects p
          ON p.id = pt.project_id
         AND (aud = 'owner' OR p.visibility_level = 'public' OR (aud = 'shared' AND p.visibility_level = 'unlisted'))
    ) ON pt.technology_id = t.id
     AND p.user_id = pp.user_id
    WHERE pp.id = v_pillar_id
      AND (aud = 'owner' OR pp.visibility_level = 'public' OR (aud = 'shared' AND pp.visibility_level = 'unlisted'))
    GROUP BY t.slug
$$;

-- career_path_scoring.sql, recipe 2
CREATE FUNCTION pg_temp.recipe2(aud TEXT, v_pillar_id UUID)
RETURNS TABLE (slug TEXT, total_evidence_score BIGINT, supporting_projects_count BIGINT, unrated_evidence_count BIGINT)
LANGUAGE sql AS $$
    SELECT
        s.slug,
        COALESCE(SUM(ps.skill_relevance_weight * COALESCE(ps.skill_mastery_level, 3)), 0),
        COUNT(DISTINCT ps.project_id),
        COUNT(ps.project_id) FILTER (WHERE ps.skill_mastery_level IS NULL)
    FROM career.professional_pillars pp
    JOIN career.pillars_skills psbl ON psbl.pillar_id = pp.id
    JOIN career.skills s ON psbl.skill_id = s.id
    LEFT JOIN (
        career.projects_skills ps
        JOIN career.projects p
          ON p.id = ps.project_id
         AND (aud = 'owner' OR p.visibility_level = 'public' OR (aud = 'shared' AND p.visibility_level = 'unlisted'))
    ) ON ps.skill_id = s.id
     AND p.user_id = pp.user_id
    WHERE pp.id = v_pillar_id
      AND (aud = 'owner' OR pp.visibility_level = 'public' OR (aud = 'shared' AND pp.visibility_level = 'unlisted'))
    GROUP BY s.slug
$$;

-- career_path_scoring.sql, recipe 3
CREATE FUNCTION pg_temp.recipe3(aud TEXT, v_master_career_path_id UUID)
RETURNS TABLE (pillar_slug TEXT, raw_pillar_score NUMERIC, weighted_composite_score NUMERIC, visible_projects_count BIGINT)
LANGUAGE sql AS $$
    WITH pillar_tech_evidence AS (
        SELECT
            mpp.pillar_id,
            ptl.technology_id,
            ptl.importance_weight,
            MAX(pt.tech_relevance_weight * COALESCE(pt.tech_mastery_level, 3)) AS best_evidence
        FROM career.master_paths_pillars mpp
        JOIN career.pillars_technologies ptl ON ptl.pillar_id = mpp.pillar_id
        LEFT JOIN (
            career.pillars_projects pp_proj
            JOIN career.projects p
              ON p.id = pp_proj.project_id
             AND (aud = 'owner' OR p.visibility_level = 'public' OR (aud = 'shared' AND p.visibility_level = 'unlisted'))
            JOIN career.projects_technologies pt ON pt.project_id = p.id
        ) ON pp_proj.pillar_id = ptl.pillar_id
         AND pt.technology_id = ptl.technology_id
        WHERE mpp.master_career_path_id = v_master_career_path_id
        GROUP BY mpp.pillar_id, ptl.technology_id, ptl.importance_weight
    ),
    pillar_scores AS (
        SELECT
            pillar_id,
            SUM(importance_weight * COALESCE(best_evidence, 0))::numeric
                / NULLIF(SUM(importance_weight), 0) AS raw_score
        FROM pillar_tech_evidence
        GROUP BY pillar_id
    )
    SELECT
        pp.slug,
        ROUND(COALESCE(ps.raw_score, 0), 1),
        ROUND(COALESCE(ps.raw_score, 0) * (mpp.emphasis_weight / 10.0), 1),
        (
            SELECT COUNT(*)
            FROM career.pillars_projects x
            JOIN career.projects p2
              ON p2.id = x.project_id
             AND (aud = 'owner' OR p2.visibility_level = 'public' OR (aud = 'shared' AND p2.visibility_level = 'unlisted'))
            WHERE x.pillar_id = pp.id
        )
    FROM career.master_career_paths mcp
    JOIN career.master_paths_pillars mpp ON mpp.master_career_path_id = mcp.id
    JOIN career.professional_pillars pp ON mpp.pillar_id = pp.id
    LEFT JOIN pillar_scores ps ON ps.pillar_id = pp.id
    WHERE mcp.id = v_master_career_path_id
      AND (aud = 'owner' OR mcp.visibility_level = 'public' OR (aud = 'shared' AND mcp.visibility_level = 'unlisted'))
      AND (aud = 'owner' OR pp.visibility_level = 'public' OR (aud = 'shared' AND pp.visibility_level = 'unlisted'))
$$;

-- career_path_scoring.sql, recipe 4 (privacy-relevant columns only)
CREATE FUNCTION pg_temp.recipe4(aud TEXT, v_username TEXT, v_path_id UUID)
RETURNS TABLE (title TEXT, share_token UUID, pillar_count INT)
LANGUAGE sql AS $$
    SELECT
        mcp.title::TEXT,
        CASE WHEN aud = 'owner' THEN mcp.share_token END,
        (
            SELECT COUNT(*)::INT
            FROM career.master_paths_pillars mpp2
            JOIN career.professional_pillars pp2 ON mpp2.pillar_id = pp2.id
            WHERE mpp2.master_career_path_id = mcp.id
              AND (aud = 'owner' OR pp2.visibility_level = 'public' OR (aud = 'shared' AND pp2.visibility_level = 'unlisted'))
        )
    FROM career.users u
    JOIN career.master_career_paths mcp ON mcp.user_id = u.id
     AND ((v_path_id IS NULL AND mcp.is_primary = TRUE AND aud <> 'shared') OR mcp.id = v_path_id)
    WHERE u.username = v_username
      AND (aud = 'owner' OR u.is_active)
      AND (aud = 'owner' OR mcp.visibility_level = 'public' OR (aud = 'shared' AND mcp.visibility_level = 'unlisted'))
$$;

-- career_path_scoring.sql, recipe 5 (share link -> the one path it opens)
CREATE FUNCTION pg_temp.recipe5(v_username TEXT, v_token UUID)
RETURNS UUID
LANGUAGE sql AS $$
    SELECT mcp.id
    FROM career.users u
    JOIN career.master_career_paths mcp ON mcp.user_id = u.id
    WHERE u.username = v_username
      AND mcp.share_token = v_token
      AND u.is_active
      AND mcp.visibility_level IN ('public', 'unlisted')
$$;

-- project_tree.sql (traversal) -- tech_skill_rollups.sql walks the same nodes
CREATE FUNCTION pg_temp.tree(aud TEXT, v_root_project_id UUID)
RETURNS TABLE (id UUID, title TEXT, breadcrumbs TEXT[])
LANGUAGE sql AS $$
    WITH RECURSIVE project_tree AS (
        SELECT p.id, p.title::TEXT, ARRAY[p.title]::TEXT[] AS breadcrumbs
        FROM career.projects p
        WHERE p.id = v_root_project_id
          AND (aud = 'owner' OR p.visibility_level = 'public' OR (aud = 'shared' AND p.visibility_level = 'unlisted'))
        UNION ALL
        SELECT c.id, c.title::TEXT, pt.breadcrumbs || c.title::TEXT
        FROM career.projects c
        JOIN project_tree pt ON c.parent_id = pt.id
        WHERE (aud = 'owner' OR c.visibility_level = 'public' OR (aud = 'shared' AND c.visibility_level = 'unlisted'))
    )
    SELECT * FROM project_tree
$$;

-- tech_skill_rollups.sql (technology rollup), as a sorted slug list
CREATE FUNCTION pg_temp.rollup(aud TEXT, v_root_project_id UUID)
RETURNS TEXT
LANGUAGE sql AS $$
    SELECT string_agg(DISTINCT t.slug, ', ' ORDER BY t.slug)
    FROM pg_temp.tree(aud, v_root_project_id) n
    JOIN career.projects_technologies pt ON pt.project_id = n.id
    JOIN career.technologies t ON t.id = pt.technology_id
$$;

-- -----------------------------------------------------------------------------
-- ASSERTIONS
-- -----------------------------------------------------------------------------
DO $$
DECLARE
    c_pillar UUID := 'f2000000-0000-0000-0000-000000000001';
    c_secret_pillar UUID := 'f2000000-0000-0000-0000-000000000002';
    c_path UUID := 'f3000000-0000-0000-0000-000000000001';
    c_tree_root UUID := 'f4000000-0000-0000-0000-000000000001';
    c_private_root UUID := 'f4000000-0000-0000-0000-000000000005';
    c_path_b UUID := 'f3000000-0000-0000-0000-000000000002';
    c_path_c UUID := 'f3000000-0000-0000-0000-000000000003';
    c_inactive_path UUID := 'f3000000-0000-0000-0000-000000000004';
    tok_a UUID;
    tok_b UUID;
    tok_c UUID;
    tok_inactive UUID;

    r RECORD;
    v_count INT;
    v_text TEXT;
    passed_count INT := 0;
    failed_count INT := 0;

BEGIN
    RAISE NOTICE '=======================================================';
    RAISE NOTICE '🔍 STARTING QUERY FIXES & AUDIENCE PRIVACY SUITE';
    RAISE NOTICE '=======================================================';

    -- =========================================================================
    -- SCORING FIXES (public audience)
    -- =========================================================================

    -- TEST 1: project counts only include projects that use the technology
    -- Public Go evidence comes from P1 only. Before the fix every technology
    -- showed the count of all public projects.
    SELECT * INTO r FROM pg_temp.recipe1('public', c_pillar) WHERE slug = 'go';
    IF r.supporting_projects_count = 1 THEN passed_count := passed_count + 1; RAISE NOTICE '  [PASS] Test 1: Go supported by exactly 1 public project.';
    ELSE failed_count := failed_count + 1; RAISE WARNING '  [FAIL] Test 1: Expected 1, got %', r.supporting_projects_count; END IF;

    -- TEST 2: a technology with no evidence has 0 projects and 0 evidence
    SELECT * INTO r FROM pg_temp.recipe1('public', c_pillar) WHERE slug = 'sql';
    IF r.supporting_projects_count = 0 AND r.total_evidence_score = 0 THEN passed_count := passed_count + 1; RAISE NOTICE '  [PASS] Test 2: SQL (no evidence) has 0 projects and 0 evidence.';
    ELSE failed_count := failed_count + 1; RAISE WARNING '  [FAIL] Test 2: Expected 0 / 0, got % / %', r.supporting_projects_count, r.total_evidence_score; END IF;

    -- TEST 3: unrated mastery counts as neutral 3 and is reported (8 x 3 = 24)
    SELECT * INTO r FROM pg_temp.recipe1('public', c_pillar) WHERE slug = 'typescript';
    IF r.total_evidence_score = 24 AND r.unrated_evidence_count = 1 AND r.supporting_projects_count = 1 THEN passed_count := passed_count + 1; RAISE NOTICE '  [PASS] Test 3: Unrated TypeScript scores 24 and is flagged.';
    ELSE failed_count := failed_count + 1; RAISE WARNING '  [FAIL] Test 3: Expected 24 / 1 / 1, got % / % / %', r.total_evidence_score, r.unrated_evidence_count, r.supporting_projects_count; END IF;

    -- TEST 4: skills follow the same rules (7 x 3 = 21, 1 project, 1 unrated)
    SELECT * INTO r FROM pg_temp.recipe2('public', c_pillar) WHERE slug = 'technical-leadership';
    IF r.total_evidence_score = 21 AND r.supporting_projects_count = 1 AND r.unrated_evidence_count = 1 THEN passed_count := passed_count + 1; RAISE NOTICE '  [PASS] Test 4: Skill scoring counts unrated evidence and real projects only.';
    ELSE failed_count := failed_count + 1; RAISE WARNING '  [FAIL] Test 4: Expected 21 / 1 / 1, got % / % / %', r.total_evidence_score, r.supporting_projects_count, r.unrated_evidence_count; END IF;

    -- TEST 5: pillar radar uses only the pillar's own technologies
    -- Public best evidence: Go 45, TypeScript 24, SQL 0 -> (450 + 96 + 0) / 20 = 27.3
    -- Emphasis 5 -> 13.7. Before the fix: AVG over CSS3, Figma and Go = 20.0
    SELECT * INTO r FROM pg_temp.recipe3('public', c_path) WHERE pillar_slug = 'backend-fixture';
    IF r.raw_pillar_score = 27.3 AND r.weighted_composite_score = 13.7 THEN passed_count := passed_count + 1; RAISE NOTICE '  [PASS] Test 5: Public radar 27.3, weighted 13.7.';
    ELSE failed_count := failed_count + 1; RAISE WARNING '  [FAIL] Test 5: Expected 27.3 / 13.7, got % / %', r.raw_pillar_score, r.weighted_composite_score; END IF;

    -- =========================================================================
    -- AUDIENCES ON SCORING (owner / shared / public)
    -- Go evidence: P1 public 45, P6 unlisted 24, P4 private 50
    -- =========================================================================

    -- TEST 6: Go evidence grows with the audience: public 45, shared 69, owner 119
    SELECT string_agg(a || '=' || x.total_evidence_score || '/' || x.supporting_projects_count, ' ' ORDER BY a) INTO v_text
    FROM unnest(ARRAY['owner', 'public', 'shared']) a, pg_temp.recipe1(a, c_pillar) x
    WHERE x.slug = 'go';
    IF v_text = 'owner=119/3 public=45/1 shared=69/2' THEN passed_count := passed_count + 1; RAISE NOTICE '  [PASS] Test 6: Go evidence per audience: %', v_text;
    ELSE failed_count := failed_count + 1; RAISE WARNING '  [FAIL] Test 6: Expected owner=119/3 public=45/1 shared=69/2, got %', v_text; END IF;

    -- TEST 7: radar per audience. Best Go: public 45, shared 45, owner 50
    -- Visible pillar projects: public 2 (P1, P2), shared 3 (+P6), owner 4 (+P4)
    SELECT string_agg(a || '=' || x.raw_pillar_score || '/' || x.visible_projects_count, ' ' ORDER BY a) INTO v_text
    FROM unnest(ARRAY['owner', 'public', 'shared']) a, pg_temp.recipe3(a, c_path) x
    WHERE x.pillar_slug = 'backend-fixture';
    IF v_text = 'owner=29.8/4 public=27.3/2 shared=27.3/3' THEN passed_count := passed_count + 1; RAISE NOTICE '  [PASS] Test 7: Radar per audience: %', v_text;
    ELSE failed_count := failed_count + 1; RAISE WARNING '  [FAIL] Test 7: Expected owner=29.8/4 public=27.3/2 shared=27.3/3, got %', v_text; END IF;

    -- TEST 8: a private pillar is invisible outside the owner view
    -- (recipe 1 returns no rows; the radar leaves it out)
    SELECT COUNT(*) INTO v_count FROM pg_temp.recipe1('public', c_secret_pillar);
    SELECT v_count + COUNT(*) INTO v_count FROM pg_temp.recipe1('shared', c_secret_pillar);
    SELECT v_count + COUNT(*) INTO v_count FROM pg_temp.recipe3('public', c_path) WHERE pillar_slug = 'secret-pillar';
    IF v_count = 0 AND (SELECT COUNT(*) FROM pg_temp.recipe1('owner', c_secret_pillar)) = 1 THEN passed_count := passed_count + 1; RAISE NOTICE '  [PASS] Test 8: Private pillar hidden from shared/public, visible to owner.';
    ELSE failed_count := failed_count + 1; RAISE WARNING '  [FAIL] Test 8: Private pillar leaked (% rows)', v_count; END IF;

    -- TEST 9: share_token is returned to the owner only
    -- It is the key to unlisted content; before the fix anyone could read it.
    SELECT string_agg(a || '=' || (x.share_token IS NOT NULL)::TEXT || '/' || x.pillar_count, ' ' ORDER BY a) INTO v_text
    FROM unnest(ARRAY['owner', 'public', 'shared']) a, pg_temp.recipe4(a, 'scoring_fixture', c_path) x;
    IF v_text = 'owner=true/2 public=false/1 shared=false/1' THEN passed_count := passed_count + 1; RAISE NOTICE '  [PASS] Test 9: share_token owner-only; private pillar hidden in summary card.';
    ELSE failed_count := failed_count + 1; RAISE WARNING '  [FAIL] Test 9: Expected owner=true/2 public=false/1 shared=false/1, got %', v_text; END IF;

    -- =========================================================================
    -- TREE & ROLLUP PRIVACY
    -- =========================================================================

    -- TEST 10: nodes per audience from T1
    -- public: T1, T2 | shared: + T6 | owner: + T3, T4 (all 5)
    SELECT string_agg(a || '=' || (SELECT COUNT(*) FROM pg_temp.tree(a, c_tree_root)), ' ' ORDER BY a) INTO v_text
    FROM unnest(ARRAY['owner', 'public', 'shared']) a;
    IF v_text = 'owner=5 public=2 shared=3' THEN passed_count := passed_count + 1; RAISE NOTICE '  [PASS] Test 10: Tree nodes per audience: %', v_text;
    ELSE failed_count := failed_count + 1; RAISE WARNING '  [FAIL] Test 10: Expected owner=5 public=2 shared=3, got %', v_text; END IF;

    -- TEST 11: no private title leaks through breadcrumbs (public or shared)
    SELECT COUNT(*) INTO v_count
    FROM unnest(ARRAY['public', 'shared']) a, pg_temp.tree(a, c_tree_root) n
    WHERE 'Tree T3 Secret Component' = ANY (n.breadcrumbs);
    IF v_count = 0 THEN passed_count := passed_count + 1; RAISE NOTICE '  [PASS] Test 11: Private title never appears in public or shared breadcrumbs.';
    ELSE failed_count := failed_count + 1; RAISE WARNING '  [FAIL] Test 11: Private title found in % paths', v_count; END IF;

    -- TEST 12: a private root returns nothing outside the owner view
    SELECT string_agg(a || '=' || (SELECT COUNT(*) FROM pg_temp.tree(a, c_private_root)), ' ' ORDER BY a) INTO v_text
    FROM unnest(ARRAY['owner', 'public', 'shared']) a;
    IF v_text = 'owner=1 public=0 shared=0' THEN passed_count := passed_count + 1; RAISE NOTICE '  [PASS] Test 12: Private root per audience: %', v_text;
    ELSE failed_count := failed_count + 1; RAISE WARNING '  [FAIL] Test 12: Expected owner=1 public=0 shared=0, got %', v_text; END IF;

    -- TEST 13: technology rollups per audience
    -- Before the fix, Rust (T4, a public node under private T3) leaked publicly.
    SELECT string_agg(a || '=[' || pg_temp.rollup(a, c_tree_root) || ']', ' ' ORDER BY a) INTO v_text
    FROM unnest(ARRAY['owner', 'public', 'shared']) a;
    IF v_text = 'owner=[docker, nodejs, python, rust, svelte] public=[nodejs, python] shared=[nodejs, python, svelte]' THEN passed_count := passed_count + 1; RAISE NOTICE '  [PASS] Test 13: Rollups per audience: %', v_text;
    ELSE failed_count := failed_count + 1; RAISE WARNING '  [FAIL] Test 13: Unexpected rollups: %', v_text; END IF;

    -- TEST 14: an unknown audience fails closed (behaves like public)
    SELECT COUNT(*) INTO v_count FROM pg_temp.tree('publc', c_tree_root);
    IF v_count = 2 AND pg_temp.rollup('publc', c_tree_root) = 'nodejs, python' THEN passed_count := passed_count + 1; RAISE NOTICE '  [PASS] Test 14: Unknown audience fails closed (public only).';
    ELSE failed_count := failed_count + 1; RAISE WARNING '  [FAIL] Test 14: Unknown audience returned % nodes', v_count; END IF;

    -- =========================================================================
    -- SHARE LINK SCOPE & INACTIVE USERS (spec known issues 11-12)
    -- =========================================================================
    SELECT share_token INTO tok_a FROM career.master_career_paths WHERE id = c_path;
    SELECT share_token INTO tok_b FROM career.master_career_paths WHERE id = c_path_b;
    SELECT share_token INTO tok_c FROM career.master_career_paths WHERE id = c_path_c;
    SELECT share_token INTO tok_inactive FROM career.master_career_paths WHERE id = c_inactive_path;

    -- TEST 15: a token resolves to its own path only, and only when that path
    -- is shareable (public/unlisted) and the user is active
    v_text := concat_ws(' ',
        'A=' || COALESCE((pg_temp.recipe5('scoring_fixture', tok_a) = c_path)::TEXT, 'none'),
        'B=' || COALESCE((pg_temp.recipe5('scoring_fixture', tok_b) = c_path_b)::TEXT, 'none'),
        'C=' || COALESCE(pg_temp.recipe5('scoring_fixture', tok_c)::TEXT, 'none'),
        'other_user=' || COALESCE(pg_temp.recipe5('scoring_fixture', tok_inactive)::TEXT, 'none'),
        'inactive=' || COALESCE(pg_temp.recipe5('inactive_fixture', tok_inactive)::TEXT, 'none'));
    IF v_text = 'A=true B=true C=none other_user=none inactive=none' THEN passed_count := passed_count + 1; RAISE NOTICE '  [PASS] Test 15: Token resolution: %', v_text;
    ELSE failed_count := failed_count + 1; RAISE WARNING '  [FAIL] Test 15: Expected A=true B=true C=none other_user=none inactive=none, got %', v_text; END IF;

    -- TEST 16: a token for path B shows path B and its pillars, not the primary
    -- path; the same path stays hidden from the public
    SELECT string_agg(x.title || '/' || x.pillar_count, ' ') INTO v_text
    FROM pg_temp.recipe4('shared', 'scoring_fixture', c_path_b) x;
    SELECT COUNT(*) INTO v_count FROM pg_temp.recipe4('public', 'scoring_fixture', c_path_b);
    IF v_text = 'Fixture Path B/1' AND v_count = 0 THEN passed_count := passed_count + 1; RAISE NOTICE '  [PASS] Test 16: Shared view of path B shows path B only.';
    ELSE failed_count := failed_count + 1; RAISE WARNING '  [FAIL] Test 16: Expected Fixture Path B/1 and 0 public rows, got % and %', v_text, v_count; END IF;

    -- TEST 17: a shared view without a resolved path shows nothing (fails
    -- closed instead of falling back to the primary path)
    SELECT COUNT(*) INTO v_count FROM pg_temp.recipe4('shared', 'scoring_fixture', NULL);
    IF v_count = 0 THEN passed_count := passed_count + 1; RAISE NOTICE '  [PASS] Test 17: Shared view without a path returns nothing.';
    ELSE failed_count := failed_count + 1; RAISE WARNING '  [FAIL] Test 17: Expected 0 rows, got %', v_count; END IF;

    -- TEST 18: an inactive user is hidden from public and shared, not from owner
    v_text := concat_ws(' ',
        'owner=' || (SELECT COUNT(*) FROM pg_temp.recipe4('owner', 'inactive_fixture', NULL)),
        'public=' || (SELECT COUNT(*) FROM pg_temp.recipe4('public', 'inactive_fixture', NULL)),
        'shared=' || (SELECT COUNT(*) FROM pg_temp.recipe4('shared', 'inactive_fixture', c_inactive_path)));
    IF v_text = 'owner=1 public=0 shared=0' THEN passed_count := passed_count + 1; RAISE NOTICE '  [PASS] Test 18: Inactive user per audience: %', v_text;
    ELSE failed_count := failed_count + 1; RAISE WARNING '  [FAIL] Test 18: Expected owner=1 public=0 shared=0, got %', v_text; END IF;

    -- -------------------------------------------------------------------------
    -- FINAL SUMMARY
    -- -------------------------------------------------------------------------
    RAISE NOTICE '=======================================================';
    RAISE NOTICE '🏁 QUERY FIXES & AUDIENCE PRIVACY SUITE COMPLETE: % Passed, % Failed', passed_count, failed_count;
    RAISE NOTICE '=======================================================';

    IF failed_count > 0 THEN
        RAISE EXCEPTION 'Query fixes test suite failed with % failures.', failed_count;
    END IF;
END $$;

ROLLBACK;
