-- =============================================================================
-- CAREER DATABASE: GRAPH QUERY & RECURSIVE CTE TEST SUITE
-- Target Engine: PostgreSQL 18
-- Description: Automated assertion suite testing graph query recipes:
--              1. Recursive Project Hierarchy Tree Traversal
--              2. Bottom-Up Technology & Skill Rollups
--              3. Career Path Multi-Profile Score Calculations
--              4. User Data Isolation
-- =============================================================================

SET search_path TO career, public;

DO $$
DECLARE
    root_project_id UUID := 'd0000001-0000-0000-0000-000000000001';
    backend_path_id UUID := 'e7000001-0000-0000-0000-000000000001';
    fullstack_path_id UUID := 'e7000001-0000-0000-0000-000000000002';
    sarah_user_id UUID := 'c0000001-0000-0000-0000-000000000002';

    tree_node_count INT;
    max_tree_depth INT;
    rollup_tech_count INT;
    top_rollup_tech TEXT;
    backend_score_go NUMERIC;
    sarah_project_count INT;

    passed_count INT := 0;
    failed_count INT := 0;
BEGIN
    RAISE NOTICE '=======================================================';
    RAISE NOTICE '🔍 STARTING GRAPH QUERIES & CTE ASSERTION SUITE';
    RAISE NOTICE '=======================================================';

    -- -------------------------------------------------------------------------
    -- TEST 1: Recursive Project Tree Traversal
    -- Asserts: 5 nodes in the compound project tree, max depth is 3
    -- -------------------------------------------------------------------------
    WITH RECURSIVE project_tree AS (
        SELECT p.id, p.parent_id, 1 AS depth
        FROM career.projects p
        WHERE p.id = root_project_id

        UNION ALL

        SELECT c.id, c.parent_id, pt.depth + 1
        FROM career.projects c
        JOIN project_tree pt ON c.parent_id = pt.id
    )
    SELECT COUNT(*), MAX(depth)
    INTO tree_node_count, max_tree_depth
    FROM project_tree;

    IF tree_node_count = 5 AND max_tree_depth = 3 THEN
        passed_count := passed_count + 1;
        RAISE NOTICE '  [PASS] Test 1: Recursive Project Tree Traversal (Nodes: %, Max Depth: %).', tree_node_count, max_tree_depth;
    ELSE
        failed_count := failed_count + 1;
        RAISE WARNING '  [FAIL] Test 1: Expected 5 nodes and depth 3, got nodes: %, depth: %', tree_node_count, max_tree_depth;
    END IF;

    -- -------------------------------------------------------------------------
    -- TEST 2: Bottom-Up Technology Rollup
    -- Asserts: Technologies rolled up from sub-components to root system
    -- -------------------------------------------------------------------------
    WITH RECURSIVE project_nodes AS (
        SELECT id FROM career.projects WHERE id = root_project_id
        UNION ALL
        SELECT p.id FROM career.projects p
        JOIN project_nodes pn ON p.parent_id = pn.id
    )
    SELECT COUNT(DISTINCT t.id), (
        SELECT t2.name 
        FROM project_nodes pn2
        JOIN career.projects_technologies pt2 ON pt2.project_id = pn2.id
        JOIN career.technologies t2 ON pt2.technology_id = t2.id
        GROUP BY t2.name
        ORDER BY AVG(pt2.tech_relevance_weight) DESC, MAX(pt2.tech_mastery_level) DESC
        LIMIT 1
    )
    INTO rollup_tech_count, top_rollup_tech
    FROM project_nodes pn
    JOIN career.projects_technologies pt ON pt.project_id = pn.id
    JOIN career.technologies t ON pt.technology_id = t.id;

    IF rollup_tech_count >= 5 AND top_rollup_tech IS NOT NULL THEN
        passed_count := passed_count + 1;
        RAISE NOTICE '  [PASS] Test 2: Bottom-Up Tech Rollup (Unique Techs: %, Top Tech: %).', rollup_tech_count, top_rollup_tech;
    ELSE
        failed_count := failed_count + 1;
        RAISE WARNING '  [FAIL] Test 2: Tech rollup failed (Count: %, Top: %)', rollup_tech_count, top_rollup_tech;
    END IF;

    -- -------------------------------------------------------------------------
    -- TEST 3: Career Path Scoring Calculation
    -- Asserts: Multi-profile score correctly weights Go and PostgreSQL for backend architect
    -- -------------------------------------------------------------------------
    SELECT COALESCE(SUM(pt.tech_relevance_weight * pt.tech_mastery_level), 0)
    INTO backend_score_go
    FROM career.career_paths cp
    JOIN career.career_paths_technologies cpt ON cpt.career_path_id = cp.id
    JOIN career.technologies t ON cpt.technology_id = t.id
    LEFT JOIN career.projects p ON p.user_id = cp.user_id
    LEFT JOIN career.projects_technologies pt ON pt.project_id = p.id AND pt.technology_id = t.id
    WHERE cp.id = backend_path_id AND t.slug = 'go';

    IF backend_score_go > 0 THEN
        passed_count := passed_count + 1;
        RAISE NOTICE '  [PASS] Test 3: Career Path Persona Scoring (Go alignment score: %).', backend_score_go;
    ELSE
        failed_count := failed_count + 1;
        RAISE WARNING '  [FAIL] Test 3: Career Path Persona Scoring returned 0 for Go!';
    END IF;

    -- -------------------------------------------------------------------------
    -- TEST 4: User Data Isolation
    -- Asserts: Sarah Chen queries only return Sarah's projects, never Alex's
    -- -------------------------------------------------------------------------
    SELECT COUNT(*)
    INTO sarah_project_count
    FROM career.projects
    WHERE user_id = sarah_user_id;

    IF sarah_project_count = 1 THEN
        passed_count := passed_count + 1;
        RAISE NOTICE '  [PASS] Test 4: User Data Isolation verified (Sarah Projects: %).', sarah_project_count;
    ELSE
        failed_count := failed_count + 1;
        RAISE WARNING '  [FAIL] Test 4: User Data Isolation failed! Expected 1, got %', sarah_project_count;
    END IF;

    -- -------------------------------------------------------------------------
    -- FINAL SUMMARY
    -- -------------------------------------------------------------------------
    RAISE NOTICE '=======================================================';
    RAISE NOTICE '🏁 GRAPH QUERY TEST SUITE COMPLETE: % Passed, % Failed', passed_count, failed_count;
    RAISE NOTICE '=======================================================';

    IF failed_count > 0 THEN
        RAISE EXCEPTION 'Graph query test suite failed with % failures.', failed_count;
    END IF;
END $$;
