-- =============================================================================
-- CAREER DATABASE: QUERY FIXES TEST SUITE
-- Target Engine: PostgreSQL 18
-- Description: Regression tests for the query files (issues 1-3 and 6 in the
--              Match System Tech Spec):
--              career_path_scoring.sql
--                1. Supporting project counts only count projects using the item
--                2. Unrated mastery (NULL) counts as neutral 3 and is reported
--                3. Pillar radar only scores the pillar's own technologies
--                4. Private projects never count, in every recipe
--              project_tree.sql and tech_skill_rollups.sql
--                5. In public views a private node cuts off its whole branch
--                6. The owner view (include_private = true) still sees everything
--
-- Uses its own small fixture inside a transaction that is rolled back,
-- so it does not depend on (or change) the demo profile seeds.
--
-- NOTE: the queries below mirror the query files with psql variables replaced
-- by PL/pgSQL variables. If a query file changes, update the matching copy here.
--
-- Fixture (one user, one pillar "Backend", one master path, emphasis 5):
--   Pillar technologies: Go (importance 10), TypeScript (4), SQL (6)
--   Pillar skills:       Technical Leadership (importance 8)
--   P1 public : Go 9x5, CSS3 5x2, Figma 5x1, Technical Leadership 7xNULL
--   P2 public : TypeScript 8xNULL
--   P3 public : CSS3 6x3, Problem Solving 6x4   (not linked to the pillar)
--   P4 private: Go 10x5                          (linked to the pillar)
--   Pillar projects: P1, P2, P4
--
-- Tree fixture (same user):
--   T1 public  (root, Node.js)
--   ├─ T2 public  (Python)
--   └─ T3 private (Docker)
--      └─ T4 public (Rust)     <- public node under a private parent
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
    ('f1000000-0000-0000-0000-000000000004', 'f0000000-0000-0000-0000-000000000001', 'Fixture P4', '2024-04-01', 'private');

INSERT INTO projects_technologies (project_id, technology_id, tech_relevance_weight, tech_mastery_level) VALUES
    ('f1000000-0000-0000-0000-000000000001', 'a0000001-0000-0000-0000-000000000001', 9, 5),     -- P1 Go
    ('f1000000-0000-0000-0000-000000000001', 'a0000001-0000-0000-0000-000000000009', 5, 2),     -- P1 CSS3
    ('f1000000-0000-0000-0000-000000000001', 'a0000001-0000-0000-0000-000000000035', 5, 1),     -- P1 Figma
    ('f1000000-0000-0000-0000-000000000002', 'a0000001-0000-0000-0000-000000000002', 8, NULL),  -- P2 TypeScript (unrated)
    ('f1000000-0000-0000-0000-000000000003', 'a0000001-0000-0000-0000-000000000009', 6, 3),     -- P3 CSS3
    ('f1000000-0000-0000-0000-000000000004', 'a0000001-0000-0000-0000-000000000001', 10, 5);    -- P4 Go (private)

INSERT INTO projects_skills (project_id, skill_id, skill_relevance_weight, skill_mastery_level) VALUES
    ('f1000000-0000-0000-0000-000000000001', 'b0000001-0000-0000-0000-000000000001', 7, NULL),  -- P1 Technical Leadership (unrated)
    ('f1000000-0000-0000-0000-000000000003', 'b0000001-0000-0000-0000-000000000003', 6, 4);     -- P3 Problem Solving

INSERT INTO professional_pillars (id, user_id, title, slug) VALUES
    ('f2000000-0000-0000-0000-000000000001', 'f0000000-0000-0000-0000-000000000001', 'Backend Fixture', 'backend-fixture');

INSERT INTO pillars_technologies (pillar_id, technology_id, importance_weight) VALUES
    ('f2000000-0000-0000-0000-000000000001', 'a0000001-0000-0000-0000-000000000001', 10),  -- Go
    ('f2000000-0000-0000-0000-000000000001', 'a0000001-0000-0000-0000-000000000002', 4),   -- TypeScript
    ('f2000000-0000-0000-0000-000000000001', 'a0000001-0000-0000-0000-000000000004', 6);   -- SQL (no evidence)

INSERT INTO pillars_skills (pillar_id, skill_id, importance_weight) VALUES
    ('f2000000-0000-0000-0000-000000000001', 'b0000001-0000-0000-0000-000000000001', 8);   -- Technical Leadership

INSERT INTO pillars_projects (pillar_id, project_id) VALUES
    ('f2000000-0000-0000-0000-000000000001', 'f1000000-0000-0000-0000-000000000001'),
    ('f2000000-0000-0000-0000-000000000001', 'f1000000-0000-0000-0000-000000000002'),
    ('f2000000-0000-0000-0000-000000000001', 'f1000000-0000-0000-0000-000000000004');

INSERT INTO master_career_paths (id, user_id, title, slug) VALUES
    ('f3000000-0000-0000-0000-000000000001', 'f0000000-0000-0000-0000-000000000001', 'Fixture Path', 'fixture-path');

INSERT INTO master_paths_pillars (master_career_path_id, pillar_id, emphasis_weight) VALUES
    ('f3000000-0000-0000-0000-000000000001', 'f2000000-0000-0000-0000-000000000001', 5);

INSERT INTO projects (id, user_id, parent_id, title, start_date, visibility_level, project_type) VALUES
    ('f4000000-0000-0000-0000-000000000001', 'f0000000-0000-0000-0000-000000000001', NULL, 'Tree T1 Public Root', '2025-01-01', 'public', 'system'),
    ('f4000000-0000-0000-0000-000000000005', 'f0000000-0000-0000-0000-000000000001', NULL, 'Tree T5 Private Root', '2025-01-01', 'private', 'system');
INSERT INTO projects (id, user_id, parent_id, title, start_date, visibility_level, project_type) VALUES
    ('f4000000-0000-0000-0000-000000000002', 'f0000000-0000-0000-0000-000000000001', 'f4000000-0000-0000-0000-000000000001', 'Tree T2 Public Child', '2025-01-01', 'public', 'component'),
    ('f4000000-0000-0000-0000-000000000003', 'f0000000-0000-0000-0000-000000000001', 'f4000000-0000-0000-0000-000000000001', 'Tree T3 Secret Component', '2025-01-01', 'private', 'component');
INSERT INTO projects (id, user_id, parent_id, title, start_date, visibility_level, project_type) VALUES
    ('f4000000-0000-0000-0000-000000000004', 'f0000000-0000-0000-0000-000000000001', 'f4000000-0000-0000-0000-000000000003', 'Tree T4 Public Grandchild', '2025-01-01', 'public', 'milestone');

INSERT INTO projects_technologies (project_id, technology_id, tech_relevance_weight, tech_mastery_level) VALUES
    ('f4000000-0000-0000-0000-000000000001', 'a0000001-0000-0000-0000-000000000019', 8, 4),  -- T1 Node.js
    ('f4000000-0000-0000-0000-000000000002', 'a0000001-0000-0000-0000-000000000003', 7, 3),  -- T2 Python
    ('f4000000-0000-0000-0000-000000000003', 'a0000001-0000-0000-0000-000000000025', 9, 4),  -- T3 Docker (private)
    ('f4000000-0000-0000-0000-000000000004', 'a0000001-0000-0000-0000-000000000005', 6, 2),  -- T4 Rust (under private)
    ('f4000000-0000-0000-0000-000000000005', 'a0000001-0000-0000-0000-000000000010', 5, 3);  -- T5 Bash (private root)

-- -----------------------------------------------------------------------------
-- ASSERTIONS
-- -----------------------------------------------------------------------------
DO $$
DECLARE
    v_pillar_id UUID := 'f2000000-0000-0000-0000-000000000001';
    v_master_path_id UUID := 'f3000000-0000-0000-0000-000000000001';
    v_tree_root UUID := 'f4000000-0000-0000-0000-000000000001';
    v_private_root UUID := 'f4000000-0000-0000-0000-000000000005';
    v_count INT;
    v_slugs TEXT;
    v_titles TEXT;

    r RECORD;
    passed_count INT := 0;
    failed_count INT := 0;
BEGIN
    RAISE NOTICE '=======================================================';
    RAISE NOTICE '🔍 STARTING QUERY FIXES ASSERTION SUITE';
    RAISE NOTICE '=======================================================';

    -- Recipe 1 results, per technology
    CREATE TEMP TABLE r1 ON COMMIT DROP AS
    SELECT
        t.slug,
        COALESCE(SUM(pt.tech_relevance_weight * COALESCE(pt.tech_mastery_level, 3)), 0) AS total_evidence_score,
        COUNT(DISTINCT pt.project_id) AS supporting_projects_count,
        COUNT(pt.project_id) FILTER (WHERE pt.tech_mastery_level IS NULL) AS unrated_evidence_count
    FROM career.professional_pillars pp
    JOIN career.pillars_technologies ptbl ON ptbl.pillar_id = pp.id
    JOIN career.technologies t ON ptbl.technology_id = t.id
    LEFT JOIN (
        career.projects_technologies pt
        JOIN career.projects p
          ON p.id = pt.project_id
         AND p.visibility_level != 'private'
    ) ON pt.technology_id = t.id
     AND p.user_id = pp.user_id
    WHERE pp.id = v_pillar_id
    GROUP BY t.slug;

    -- Recipe 2 results, per skill
    CREATE TEMP TABLE r2 ON COMMIT DROP AS
    SELECT
        s.slug,
        COALESCE(SUM(ps.skill_relevance_weight * COALESCE(ps.skill_mastery_level, 3)), 0) AS total_evidence_score,
        COUNT(DISTINCT ps.project_id) AS supporting_projects_count,
        COUNT(ps.project_id) FILTER (WHERE ps.skill_mastery_level IS NULL) AS unrated_evidence_count
    FROM career.professional_pillars pp
    JOIN career.pillars_skills psbl ON psbl.pillar_id = pp.id
    JOIN career.skills s ON psbl.skill_id = s.id
    LEFT JOIN (
        career.projects_skills ps
        JOIN career.projects p
          ON p.id = ps.project_id
         AND p.visibility_level != 'private'
    ) ON ps.skill_id = s.id
     AND p.user_id = pp.user_id
    WHERE pp.id = v_pillar_id
    GROUP BY s.slug;

    -- Recipe 3 results, per pillar
    CREATE TEMP TABLE r3 ON COMMIT DROP AS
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
             AND p.visibility_level != 'private'
            JOIN career.projects_technologies pt ON pt.project_id = p.id
        ) ON pp_proj.pillar_id = ptl.pillar_id
         AND pt.technology_id = ptl.technology_id
        WHERE mpp.master_career_path_id = v_master_path_id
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
        pp.id AS pillar_id,
        ROUND(COALESCE(ps.raw_score, 0), 1) AS raw_pillar_score,
        ROUND(COALESCE(ps.raw_score, 0) * (mpp.emphasis_weight / 10.0), 1) AS weighted_composite_score,
        (
            SELECT COUNT(*)
            FROM career.pillars_projects x
            JOIN career.projects p2
              ON p2.id = x.project_id
             AND p2.visibility_level != 'private'
            WHERE x.pillar_id = pp.id
        ) AS public_projects_count
    FROM career.master_career_paths mcp
    JOIN career.master_paths_pillars mpp ON mpp.master_career_path_id = mcp.id
    JOIN career.professional_pillars pp ON mpp.pillar_id = pp.id
    LEFT JOIN pillar_scores ps ON ps.pillar_id = pp.id
    WHERE mcp.id = v_master_path_id;

    -- -------------------------------------------------------------------------
    -- TEST 1: Project counts only include projects that use the technology
    -- Go is used by P1 (public) and P4 (private); P2 and P3 do not use it.
    -- Before the fix every technology showed 3 (all public projects).
    -- -------------------------------------------------------------------------
    SELECT * INTO r FROM r1 WHERE slug = 'go';
    IF r.supporting_projects_count = 1 THEN
        passed_count := passed_count + 1;
        RAISE NOTICE '  [PASS] Test 1: Go supported by exactly 1 public project.';
    ELSE
        failed_count := failed_count + 1;
        RAISE WARNING '  [FAIL] Test 1: Expected Go supporting_projects_count 1, got %', r.supporting_projects_count;
    END IF;

    -- -------------------------------------------------------------------------
    -- TEST 2: A technology with no evidence has 0 supporting projects
    -- -------------------------------------------------------------------------
    SELECT * INTO r FROM r1 WHERE slug = 'sql';
    IF r.supporting_projects_count = 0 AND r.total_evidence_score = 0 THEN
        passed_count := passed_count + 1;
        RAISE NOTICE '  [PASS] Test 2: SQL (no evidence) has 0 projects and 0 evidence.';
    ELSE
        failed_count := failed_count + 1;
        RAISE WARNING '  [FAIL] Test 2: Expected SQL 0 projects / 0 evidence, got % / %', r.supporting_projects_count, r.total_evidence_score;
    END IF;

    -- -------------------------------------------------------------------------
    -- TEST 3: Unrated mastery counts as neutral 3 and is reported
    -- TypeScript 8 x NULL -> 8 x 3 = 24. Before the fix it scored 0.
    -- -------------------------------------------------------------------------
    SELECT * INTO r FROM r1 WHERE slug = 'typescript';
    IF r.total_evidence_score = 24 AND r.unrated_evidence_count = 1 AND r.supporting_projects_count = 1 THEN
        passed_count := passed_count + 1;
        RAISE NOTICE '  [PASS] Test 3: Unrated TypeScript scores 24 and is flagged as unrated.';
    ELSE
        failed_count := failed_count + 1;
        RAISE WARNING '  [FAIL] Test 3: Expected TypeScript 24 / 1 unrated / 1 project, got % / % / %',
            r.total_evidence_score, r.unrated_evidence_count, r.supporting_projects_count;
    END IF;

    -- -------------------------------------------------------------------------
    -- TEST 4: Private projects never add evidence (recipe 1)
    -- Go: P1 9 x 5 = 45; private P4 (10 x 5 = 50) must not count.
    -- -------------------------------------------------------------------------
    SELECT * INTO r FROM r1 WHERE slug = 'go';
    IF r.total_evidence_score = 45 THEN
        passed_count := passed_count + 1;
        RAISE NOTICE '  [PASS] Test 4: Private project excluded from Go evidence (45).';
    ELSE
        failed_count := failed_count + 1;
        RAISE WARNING '  [FAIL] Test 4: Expected Go evidence 45, got %', r.total_evidence_score;
    END IF;

    -- -------------------------------------------------------------------------
    -- TEST 5: Skills follow the same rules (recipe 2)
    -- Technical Leadership 7 x NULL -> 21, 1 project, 1 unrated.
    -- -------------------------------------------------------------------------
    SELECT * INTO r FROM r2 WHERE slug = 'technical-leadership';
    IF r.total_evidence_score = 21 AND r.supporting_projects_count = 1 AND r.unrated_evidence_count = 1 THEN
        passed_count := passed_count + 1;
        RAISE NOTICE '  [PASS] Test 5: Skill scoring counts unrated evidence and real projects only.';
    ELSE
        failed_count := failed_count + 1;
        RAISE WARNING '  [FAIL] Test 5: Expected skill 21 / 1 project / 1 unrated, got % / % / %',
            r.total_evidence_score, r.supporting_projects_count, r.unrated_evidence_count;
    END IF;

    -- -------------------------------------------------------------------------
    -- TEST 6: Pillar radar uses only the pillar's own technologies
    -- Best evidence: Go 45 (P1; private P4 ignored), TypeScript 24, SQL 0.
    -- Score = (10x45 + 4x24 + 6x0) / (10+4+6) = 546 / 20 = 27.3
    -- Before the fix: AVG over CSS3, Figma and Go on pillar projects = 20.0
    -- -------------------------------------------------------------------------
    SELECT * INTO r FROM r3;
    IF r.raw_pillar_score = 27.3 THEN
        passed_count := passed_count + 1;
        RAISE NOTICE '  [PASS] Test 6: Pillar radar score is 27.3 (pillar technologies only).';
    ELSE
        failed_count := failed_count + 1;
        RAISE WARNING '  [FAIL] Test 6: Expected raw_pillar_score 27.3, got %', r.raw_pillar_score;
    END IF;

    -- -------------------------------------------------------------------------
    -- TEST 7: Emphasis weighting applies to the corrected score
    -- 27.3 x 5/10 = 13.65 -> 13.7
    -- -------------------------------------------------------------------------
    IF r.weighted_composite_score = 13.7 THEN
        passed_count := passed_count + 1;
        RAISE NOTICE '  [PASS] Test 7: Weighted composite score is 13.7.';
    ELSE
        failed_count := failed_count + 1;
        RAISE WARNING '  [FAIL] Test 7: Expected weighted_composite_score 13.7, got %', r.weighted_composite_score;
    END IF;

    -- -------------------------------------------------------------------------
    -- TEST 8: Radar project count excludes private pillar projects
    -- Pillar projects: P1, P2 (public) and P4 (private) -> 2
    -- -------------------------------------------------------------------------
    IF r.public_projects_count = 2 THEN
        passed_count := passed_count + 1;
        RAISE NOTICE '  [PASS] Test 8: Radar counts 2 public pillar projects.';
    ELSE
        failed_count := failed_count + 1;
        RAISE WARNING '  [FAIL] Test 8: Expected 2 public pillar projects, got %', r.public_projects_count;
    END IF;

    -- -------------------------------------------------------------------------
    -- TREE & ROLLUP PRIVACY (project_tree.sql, tech_skill_rollups.sql)
    -- Mirror of both query files' traversal, run for both roots (T1, T5) in
    -- both modes (include_private false/true) at once.
    -- -------------------------------------------------------------------------
    CREATE TEMP TABLE tree_nodes ON COMMIT DROP AS
    WITH RECURSIVE project_tree AS (
        SELECT p.id, p.title, ARRAY[p.title]::TEXT[] AS breadcrumbs, include_private
        FROM career.projects p
        CROSS JOIN (VALUES (false), (true)) AS mode(include_private)
        WHERE p.id IN (v_tree_root, v_private_root)
          AND (include_private OR p.visibility_level != 'private')
        UNION ALL
        SELECT c.id, c.title, pt.breadcrumbs || c.title, pt.include_private
        FROM career.projects c
        JOIN project_tree pt ON c.parent_id = pt.id
        WHERE (pt.include_private OR c.visibility_level != 'private')
    )
    SELECT id, title, breadcrumbs, include_private
    FROM project_tree;

    -- -------------------------------------------------------------------------
    -- TEST 9: Public tree stops at the private node
    -- From T1: only T1 and T2. T3 (private) and T4 (its public child) are cut.
    -- Before the fix project_tree.sql returned all 4 nodes.
    -- -------------------------------------------------------------------------
    SELECT COUNT(*), string_agg(title, ', ' ORDER BY title)
    INTO v_count, v_titles
    FROM tree_nodes
    WHERE NOT include_private
      AND breadcrumbs[1] = 'Tree T1 Public Root';
    IF v_count = 2 AND v_titles = 'Tree T1 Public Root, Tree T2 Public Child' THEN
        passed_count := passed_count + 1;
        RAISE NOTICE '  [PASS] Test 9: Public tree returns T1 and T2 only.';
    ELSE
        failed_count := failed_count + 1;
        RAISE WARNING '  [FAIL] Test 9: Expected T1, T2; got % nodes: %', v_count, v_titles;
    END IF;

    -- -------------------------------------------------------------------------
    -- TEST 10: No private title leaks through breadcrumbs in public views
    -- -------------------------------------------------------------------------
    SELECT COUNT(*) INTO v_count
    FROM tree_nodes
    WHERE NOT include_private
      AND 'Tree T3 Secret Component' = ANY (breadcrumbs);
    IF v_count = 0 THEN
        passed_count := passed_count + 1;
        RAISE NOTICE '  [PASS] Test 10: Private title never appears in public breadcrumbs.';
    ELSE
        failed_count := failed_count + 1;
        RAISE WARNING '  [FAIL] Test 10: Private title found in % public breadcrumb paths', v_count;
    END IF;

    -- -------------------------------------------------------------------------
    -- TEST 11: Owner view still sees the whole tree (4 nodes from T1)
    -- -------------------------------------------------------------------------
    SELECT COUNT(*) INTO v_count
    FROM tree_nodes
    WHERE include_private
      AND breadcrumbs[1] = 'Tree T1 Public Root';
    IF v_count = 4 THEN
        passed_count := passed_count + 1;
        RAISE NOTICE '  [PASS] Test 11: Owner view returns all 4 nodes.';
    ELSE
        failed_count := failed_count + 1;
        RAISE WARNING '  [FAIL] Test 11: Expected 4 nodes in owner view, got %', v_count;
    END IF;

    -- -------------------------------------------------------------------------
    -- TEST 12: A private root returns nothing in public views
    -- -------------------------------------------------------------------------
    SELECT COUNT(*) INTO v_count
    FROM tree_nodes
    WHERE NOT include_private
      AND breadcrumbs[1] = 'Tree T5 Private Root';
    IF v_count = 0 THEN
        passed_count := passed_count + 1;
        RAISE NOTICE '  [PASS] Test 12: Private root returns no public rows.';
    ELSE
        failed_count := failed_count + 1;
        RAISE WARNING '  [FAIL] Test 12: Private root returned % public rows', v_count;
    END IF;

    -- -------------------------------------------------------------------------
    -- TEST 13: Public technology rollup excludes the whole private branch
    -- From T1: Node.js and Python only. Before the fix Rust (T4, public node under
    -- private T3) leaked into the public rollup.
    -- -------------------------------------------------------------------------
    SELECT string_agg(DISTINCT t.slug, ', ' ORDER BY t.slug)
    INTO v_slugs
    FROM tree_nodes tn
    JOIN career.projects_technologies pt ON pt.project_id = tn.id
    JOIN career.technologies t ON t.id = pt.technology_id
    WHERE NOT tn.include_private
      AND tn.breadcrumbs[1] = 'Tree T1 Public Root';
    IF v_slugs = 'nodejs, python' THEN
        passed_count := passed_count + 1;
        RAISE NOTICE '  [PASS] Test 13: Public rollup is Node.js and Python only.';
    ELSE
        failed_count := failed_count + 1;
        RAISE WARNING '  [FAIL] Test 13: Expected "nodejs, python", got "%"', v_slugs;
    END IF;

    -- -------------------------------------------------------------------------
    -- FINAL SUMMARY
    -- -------------------------------------------------------------------------
    RAISE NOTICE '=======================================================';
    RAISE NOTICE '🏁 QUERY FIXES TEST SUITE COMPLETE: % Passed, % Failed', passed_count, failed_count;
    RAISE NOTICE '=======================================================';

    IF failed_count > 0 THEN
        RAISE EXCEPTION 'Query fixes test suite failed with % failures.', failed_count;
    END IF;
END $$;

ROLLBACK;
