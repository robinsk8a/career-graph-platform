-- =============================================================================
-- CAREER DATABASE: PURE SQL CONSTRAINT & TRIGGER TEST SUITE
-- Target Engine: PostgreSQL 18
-- Description: Automated assertion suite testing negative scenarios,
--              business logic shields, domain validations, and cycle detection.
-- =============================================================================

SET search_path TO career, public;

DO $$
DECLARE
    test_user_id UUID := 'c0000001-0000-0000-0000-000000000001';
    dummy_project_a UUID;
    dummy_project_b UUID;
    dummy_project_c UUID;
    passed_count INT := 0;
    failed_count INT := 0;
    error_caught BOOLEAN;
BEGIN
    RAISE NOTICE '=======================================================';
    RAISE NOTICE '🧪 STARTING PURE-SQL CONSTRAINT & SHIELD TEST SUITE';
    RAISE NOTICE '=======================================================';

    -- -------------------------------------------------------------------------
    -- TEST 1: Reject malformed email in email_type domain
    -- -------------------------------------------------------------------------
    error_caught := FALSE;
    BEGIN
        INSERT INTO users (username, email, full_name, password_hash, auth_provider)
        VALUES ('bad_email_user', 'invalid-email-format', 'Bad Email', 'hash', 'local');
    EXCEPTION WHEN OTHERS THEN
        error_caught := TRUE;
    END;

    IF error_caught THEN
        passed_count := passed_count + 1;
        RAISE NOTICE '  [PASS] Test 1: Malformed email domain correctly rejected.';
    ELSE
        failed_count := failed_count + 1;
        RAISE WARNING '  [FAIL] Test 1: Malformed email was NOT rejected!';
    END IF;

    -- -------------------------------------------------------------------------
    -- TEST 2: Reject invalid slug (consecutive hyphens or uppercase) in slug_type
    -- -------------------------------------------------------------------------
    error_caught := FALSE;
    BEGIN
        INSERT INTO technologies (name, slug, category)
        VALUES ('Bad Tech', 'invalid--slug--tech', 'tool');
    EXCEPTION WHEN OTHERS THEN
        error_caught := TRUE;
    END;

    IF error_caught THEN
        passed_count := passed_count + 1;
        RAISE NOTICE '  [PASS] Test 2: Invalid slug format correctly rejected.';
    ELSE
        failed_count := failed_count + 1;
        RAISE WARNING '  [FAIL] Test 2: Invalid slug format was NOT rejected!';
    END IF;

    -- -------------------------------------------------------------------------
    -- TEST 3: Reject empty string in valid_text_type domain
    -- -------------------------------------------------------------------------
    error_caught := FALSE;
    BEGIN
        INSERT INTO skills (name, slug, category)
        VALUES ('   ', 'empty-skill', 'soft_skill');
    EXCEPTION WHEN OTHERS THEN
        error_caught := TRUE;
    END;

    IF error_caught THEN
        passed_count := passed_count + 1;
        RAISE NOTICE '  [PASS] Test 3: Whitespace-only string in valid_text_type correctly rejected.';
    ELSE
        failed_count := failed_count + 1;
        RAISE WARNING '  [FAIL] Test 3: Whitespace-only string was NOT rejected!';
    END IF;

    -- -------------------------------------------------------------------------
    -- TEST 4: Direct self-parenting in projects (A -> A)
    -- -------------------------------------------------------------------------
    dummy_project_a := gen_random_uuid();
    error_caught := FALSE;
    BEGIN
        INSERT INTO projects (id, user_id, parent_id, title, start_date)
        VALUES (dummy_project_a, test_user_id, dummy_project_a, 'Self Referencing Project', '2026-01-01');
    EXCEPTION WHEN OTHERS THEN
        error_caught := TRUE;
    END;

    IF error_caught THEN
        passed_count := passed_count + 1;
        RAISE NOTICE '  [PASS] Test 4: Direct self-parenting (A -> A) blocked by cycle trigger.';
    ELSE
        failed_count := failed_count + 1;
        RAISE WARNING '  [FAIL] Test 4: Direct self-parenting was NOT blocked!';
    END IF;

    -- -------------------------------------------------------------------------
    -- TEST 5: Indirect cyclic hierarchy (A -> B -> C -> A)
    -- -------------------------------------------------------------------------
    dummy_project_a := gen_random_uuid();
    dummy_project_b := gen_random_uuid();
    dummy_project_c := gen_random_uuid();

    -- Setup chain: A -> B -> C
    INSERT INTO projects (id, user_id, parent_id, title, start_date)
    VALUES (dummy_project_a, test_user_id, NULL, 'Root Node A', '2026-01-01');

    INSERT INTO projects (id, user_id, parent_id, title, start_date)
    VALUES (dummy_project_b, test_user_id, dummy_project_a, 'Child Node B', '2026-01-01');

    INSERT INTO projects (id, user_id, parent_id, title, start_date)
    VALUES (dummy_project_c, test_user_id, dummy_project_b, 'Child Node C', '2026-01-01');

    -- Attempt cycle: Set A's parent to C
    error_caught := FALSE;
    BEGIN
        UPDATE projects SET parent_id = dummy_project_c WHERE id = dummy_project_a;
    EXCEPTION WHEN OTHERS THEN
        error_caught := TRUE;
    END;

    -- Cleanup test nodes
    DELETE FROM projects WHERE id IN (dummy_project_a, dummy_project_b, dummy_project_c);

    IF error_caught THEN
        passed_count := passed_count + 1;
        RAISE NOTICE '  [PASS] Test 5: Indirect cyclic hierarchy (A -> B -> C -> A) blocked by cycle trigger.';
    ELSE
        failed_count := failed_count + 1;
        RAISE WARNING '  [FAIL] Test 5: Indirect cyclic hierarchy was NOT blocked!';
    END IF;

    -- -------------------------------------------------------------------------
    -- TEST 6: Prevent multiple primary master career paths per user (Partial Index)
    -- -------------------------------------------------------------------------
    error_caught := FALSE;
    BEGIN
        -- Alex Morgan already has an is_primary = TRUE master career path in seeds
        INSERT INTO master_career_paths (user_id, title, slug, is_primary)
        VALUES (test_user_id, 'Duplicate Primary Profile', 'duplicate-primary-profile', TRUE);
    EXCEPTION WHEN OTHERS THEN
        error_caught := TRUE;
    END;

    IF error_caught THEN
        passed_count := passed_count + 1;
        RAISE NOTICE '  [PASS] Test 6: Multiple is_primary=TRUE master career paths blocked by partial unique index.';
    ELSE
        failed_count := failed_count + 1;
        RAISE WARNING '  [FAIL] Test 6: Multiple primary master career paths were NOT blocked!';
    END IF;

    -- -------------------------------------------------------------------------
    -- TEST 7: Prevent duplicate feature rank in projects_technologies (Rank 1 duplication)
    -- -------------------------------------------------------------------------
    error_caught := FALSE;
    BEGIN
        -- Project d0000001-0000-0000-0000-000000000001 already has Rank 1 (PostgreSQL)
        -- Attempt to add Python also as Rank 1 to the same project
        INSERT INTO projects_technologies (project_id, technology_id, tech_feature_rank)
        VALUES ('d0000001-0000-0000-0000-000000000001', 'a0000001-0000-0000-0000-000000000003', 1);
    EXCEPTION WHEN OTHERS THEN
        error_caught := TRUE;
    END;

    IF error_caught THEN
        passed_count := passed_count + 1;
        RAISE NOTICE '  [PASS] Test 7: Duplicate tech_feature_rank in same project blocked by partial unique index.';
    ELSE
        failed_count := failed_count + 1;
        RAISE WARNING '  [FAIL] Test 7: Duplicate tech_feature_rank was NOT blocked!';
    END IF;

    -- -------------------------------------------------------------------------
    -- TEST 8: Allow multiple unranked (NULL tech_feature_rank) technologies
    -- -------------------------------------------------------------------------
    error_caught := FALSE;
    BEGIN
        -- Insert unranked technologies (NULL rank)
        INSERT INTO projects_technologies (project_id, technology_id, tech_feature_rank)
        VALUES ('d0000001-0000-0000-0000-000000000001', 'a0000001-0000-0000-0000-000000000003', NULL);

        INSERT INTO projects_technologies (project_id, technology_id, tech_feature_rank)
        VALUES ('d0000001-0000-0000-0000-000000000001', 'a0000001-0000-0000-0000-000000000005', NULL);

        -- Cleanup
        DELETE FROM projects_technologies 
        WHERE project_id = 'd0000001-0000-0000-0000-000000000001' 
          AND technology_id IN ('a0000001-0000-0000-0000-000000000003', 'a0000001-0000-0000-0000-000000000005');
    EXCEPTION WHEN OTHERS THEN
        error_caught := TRUE;
    END;

    IF NOT error_caught THEN
        passed_count := passed_count + 1;
        RAISE NOTICE '  [PASS] Test 8: Multiple NULL tech_feature_ranks successfully permitted.';
    ELSE
        failed_count := failed_count + 1;
        RAISE WARNING '  [FAIL] Test 8: Multiple NULL ranks failed to insert!';
    END IF;

    -- -------------------------------------------------------------------------
    -- TEST 9: Inverted date validation (end_date < start_date)
    -- -------------------------------------------------------------------------
    error_caught := FALSE;
    BEGIN
        INSERT INTO experiences (user_id, company, role, start_date, end_date)
        VALUES (test_user_id, 'Time Travel Inc', 'Dev', '2026-05-01', '2025-01-01');
    EXCEPTION WHEN OTHERS THEN
        error_caught := TRUE;
    END;

    IF error_caught THEN
        passed_count := passed_count + 1;
        RAISE NOTICE '  [PASS] Test 9: Inverted date range (end_date < start_date) rejected by CHECK constraint.';
    ELSE
        failed_count := failed_count + 1;
        RAISE WARNING '  [FAIL] Test 9: Inverted date range was NOT rejected!';
    END IF;

    -- -------------------------------------------------------------------------
    -- TEST 10: Inconsistent current role status (is_current=TRUE with end_date)
    -- -------------------------------------------------------------------------
    error_caught := FALSE;
    BEGIN
        INSERT INTO experiences (user_id, company, role, start_date, end_date, is_current)
        VALUES (test_user_id, 'Conflict Corp', 'Dev', '2025-01-01', '2026-01-01', TRUE);
    EXCEPTION WHEN OTHERS THEN
        error_caught := TRUE;
    END;

    IF error_caught THEN
        passed_count := passed_count + 1;
        RAISE NOTICE '  [PASS] Test 10: is_current=TRUE with non-null end_date rejected by valid_current_status shield.';
    ELSE
        failed_count := failed_count + 1;
        RAISE WARNING '  [FAIL] Test 10: Inconsistent is_current status was NOT rejected!';
    END IF;

    -- -------------------------------------------------------------------------
    -- TEST 11: Reject invalid visibility_level domain values
    -- -------------------------------------------------------------------------
    error_caught := FALSE;
    BEGIN
        INSERT INTO professional_pillars (user_id, title, slug, visibility_level)
        VALUES (test_user_id, 'Invalid Pillar Visibility', 'invalid-pillar-visibility', 'secret_classified');
    EXCEPTION WHEN OTHERS THEN
        error_caught := TRUE;
    END;

    IF error_caught THEN
        passed_count := passed_count + 1;
        RAISE NOTICE '  [PASS] Test 11: Invalid visibility_level domain value correctly rejected.';
    ELSE
        failed_count := failed_count + 1;
        RAISE WARNING '  [FAIL] Test 11: Invalid visibility_level was NOT rejected!';
    END IF;

    -- -------------------------------------------------------------------------
    -- TEST 12: Enforce emphasis_weight range on master_paths_pillars (1-10)
    -- -------------------------------------------------------------------------
    error_caught := FALSE;
    BEGIN
        -- Valid same-user link (Alex's path + Alex's pillar) with an invalid
        -- weight, so only the CHECK can reject it. Catch check_violation only:
        -- any other error (FK, NOT NULL) must not count as a pass.
        INSERT INTO master_paths_pillars (user_id, master_career_path_id, pillar_id, emphasis_weight)
        VALUES ('c0000001-0000-0000-0000-000000000001', 'a7000001-0000-0000-0000-000000000002', 'e7000001-0000-0000-0000-000000000003', 99);
    EXCEPTION WHEN check_violation THEN
        error_caught := TRUE;
    END;

    IF error_caught THEN
        passed_count := passed_count + 1;
        RAISE NOTICE '  [PASS] Test 12: Invalid emphasis_weight (> 10) in master_paths_pillars rejected by CHECK constraint.';
    ELSE
        failed_count := failed_count + 1;
        RAISE WARNING '  [FAIL] Test 12: Invalid emphasis_weight was NOT rejected!';
    END IF;

    -- -------------------------------------------------------------------------
    -- FINAL SUMMARY
    -- -------------------------------------------------------------------------
    RAISE NOTICE '=======================================================';
    RAISE NOTICE '🏁 CONSTRAINT TEST SUITE COMPLETE: % Passed, % Failed', passed_count, failed_count;
    RAISE NOTICE '=======================================================';

    IF failed_count > 0 THEN
        RAISE EXCEPTION 'Constraint test suite failed with % failures.', failed_count;
    END IF;
END $$;
