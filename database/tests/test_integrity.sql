-- =============================================================================
-- CAREER DATABASE: INTEGRITY TEST SUITE (migration 000003)
-- Target Engine: PostgreSQL 18
-- Description: Proves the integrity rules added in migration 000003:
--   1-3. Links cannot cross users (pillar <-> project, career path <-> pillar,
--        parent project <-> child project)
--   4.   share_token is unique
--   5.   experiences, educations, certifications, languages have a
--        visibility_level that defaults to 'private'
--   6.   trigger functions pin their search_path
--   7-8. Same-user links still work and still cascade on delete
--
-- Every negative test expects one exact SQLSTATE, so a test cannot pass
-- because of an unrelated error (a missing column, a typo, a NOT NULL).
--
-- Uses its own fixture inside a transaction that is rolled back, so it does
-- not depend on (or change) the demo seeds.
--
-- Fixture:
--   User A: project PA1 (+ child PA2 created in test 7), pillar KA, path MA
--   User B: project PB1, pillar KB, path MB
-- =============================================================================

SET search_path TO career, public;

BEGIN;

-- -----------------------------------------------------------------------------
-- FIXTURE
-- -----------------------------------------------------------------------------
INSERT INTO users (id, username, email, full_name, password_hash) VALUES
    ('f9000000-0000-0000-0000-00000000000a', 'integrity_a', 'integrity.a@example.com', 'Integrity A', 'not-a-real-hash'),
    ('f9000000-0000-0000-0000-00000000000b', 'integrity_b', 'integrity.b@example.com', 'Integrity B', 'not-a-real-hash');

INSERT INTO projects (id, user_id, title, start_date) VALUES
    ('f9100000-0000-0000-0000-0000000000a1', 'f9000000-0000-0000-0000-00000000000a', 'A Project 1', '2025-01-01'),
    ('f9100000-0000-0000-0000-0000000000b1', 'f9000000-0000-0000-0000-00000000000b', 'B Project 1', '2025-01-01');

INSERT INTO professional_pillars (id, user_id, title, slug) VALUES
    ('f9200000-0000-0000-0000-0000000000a1', 'f9000000-0000-0000-0000-00000000000a', 'A Pillar', 'a-pillar'),
    ('f9200000-0000-0000-0000-0000000000b1', 'f9000000-0000-0000-0000-00000000000b', 'B Pillar', 'b-pillar');

INSERT INTO master_career_paths (id, user_id, title, slug) VALUES
    ('f9300000-0000-0000-0000-0000000000a1', 'f9000000-0000-0000-0000-00000000000a', 'A Path', 'a-path'),
    ('f9300000-0000-0000-0000-0000000000b1', 'f9000000-0000-0000-0000-00000000000b', 'B Path', 'b-path');

-- -----------------------------------------------------------------------------
-- HELPER: run a statement and report the SQLSTATE it raised ('00000' if none).
-- Runs in a subtransaction, so a failed statement leaves no trace.
-- -----------------------------------------------------------------------------
CREATE FUNCTION pg_temp.sqlstate_of(stmt TEXT) RETURNS TEXT AS $$
BEGIN
    EXECUTE stmt;
    RETURN '00000';
EXCEPTION WHEN OTHERS THEN
    RETURN SQLSTATE || ' ' || SQLERRM;
END;
$$ LANGUAGE plpgsql;

DO $$
DECLARE
    a_user    CONSTANT TEXT := '''f9000000-0000-0000-0000-00000000000a''';
    b_user    CONSTANT TEXT := '''f9000000-0000-0000-0000-00000000000b''';
    a_project CONSTANT TEXT := '''f9100000-0000-0000-0000-0000000000a1''';
    b_project CONSTANT TEXT := '''f9100000-0000-0000-0000-0000000000b1''';
    a_pillar  CONSTANT TEXT := '''f9200000-0000-0000-0000-0000000000a1''';
    b_pillar  CONSTANT TEXT := '''f9200000-0000-0000-0000-0000000000b1''';
    a_path    CONSTANT TEXT := '''f9300000-0000-0000-0000-0000000000a1''';
    r1 TEXT;
    r2 TEXT;
    r3 TEXT;
    r4 TEXT;
    v_text TEXT;
    v_count INT;
    passed_count INT := 0;
    failed_count INT := 0;
BEGIN
    RAISE NOTICE '=======================================================';
    RAISE NOTICE '🔒 STARTING INTEGRITY TEST SUITE';
    RAISE NOTICE '=======================================================';

    -- -------------------------------------------------------------------------
    -- TEST 1: A pillar cannot pin another user's project (either way round)
    -- 23503 = foreign_key_violation
    -- -------------------------------------------------------------------------
    r1 := pg_temp.sqlstate_of(format(
        'INSERT INTO pillars_projects (user_id, pillar_id, project_id) VALUES (%s, %s, %s)',
        a_user, a_pillar, b_project));
    r2 := pg_temp.sqlstate_of(format(
        'INSERT INTO pillars_projects (user_id, pillar_id, project_id) VALUES (%s, %s, %s)',
        b_user, a_pillar, b_project));
    IF left(r1, 5) = '23503' AND left(r2, 5) = '23503' THEN
        passed_count := passed_count + 1;
        RAISE NOTICE '  [PASS] Test 1: Pillar cannot pin another user''s project.';
    ELSE
        failed_count := failed_count + 1;
        RAISE WARNING '  [FAIL] Test 1: Expected 23503 twice, got [%] and [%]', r1, r2;
    END IF;

    -- -------------------------------------------------------------------------
    -- TEST 2: A career path cannot include another user's pillar
    -- -------------------------------------------------------------------------
    r1 := pg_temp.sqlstate_of(format(
        'INSERT INTO master_paths_pillars (user_id, master_career_path_id, pillar_id) VALUES (%s, %s, %s)',
        a_user, a_path, b_pillar));
    r2 := pg_temp.sqlstate_of(format(
        'INSERT INTO master_paths_pillars (user_id, master_career_path_id, pillar_id) VALUES (%s, %s, %s)',
        b_user, a_path, b_pillar));
    IF left(r1, 5) = '23503' AND left(r2, 5) = '23503' THEN
        passed_count := passed_count + 1;
        RAISE NOTICE '  [PASS] Test 2: Career path cannot include another user''s pillar.';
    ELSE
        failed_count := failed_count + 1;
        RAISE WARNING '  [FAIL] Test 2: Expected 23503 twice, got [%] and [%]', r1, r2;
    END IF;

    -- -------------------------------------------------------------------------
    -- TEST 3: A project cannot have another user's project as parent
    -- (on insert, and by moving an existing project)
    -- -------------------------------------------------------------------------
    r1 := pg_temp.sqlstate_of(format(
        'INSERT INTO projects (user_id, parent_id, title, start_date) VALUES (%s, %s, ''Cross Child'', ''2025-01-01'')',
        b_user, a_project));
    r2 := pg_temp.sqlstate_of(format(
        'UPDATE projects SET parent_id = %s WHERE id = %s',
        a_project, b_project));
    IF left(r1, 5) = '23503' AND left(r2, 5) = '23503' THEN
        passed_count := passed_count + 1;
        RAISE NOTICE '  [PASS] Test 3: Parent project must belong to the same user.';
    ELSE
        failed_count := failed_count + 1;
        RAISE WARNING '  [FAIL] Test 3: Expected 23503 twice, got [%] and [%]', r1, r2;
    END IF;

    -- -------------------------------------------------------------------------
    -- TEST 4: Two career paths cannot share a share_token
    -- 23505 = unique_violation
    -- -------------------------------------------------------------------------
    r1 := pg_temp.sqlstate_of(format(
        'UPDATE master_career_paths SET share_token = (SELECT share_token FROM master_career_paths WHERE id = %s) WHERE id <> %s AND user_id = %s',
        a_path, a_path, b_user));
    IF left(r1, 5) = '23505' THEN
        passed_count := passed_count + 1;
        RAISE NOTICE '  [PASS] Test 4: Duplicate share_token rejected.';
    ELSE
        failed_count := failed_count + 1;
        RAISE WARNING '  [FAIL] Test 4: Expected 23505, got [%]', r1;
    END IF;

    -- -------------------------------------------------------------------------
    -- TEST 5: Evidence tables default to 'private' and reject bad values
    -- 23514 = check_violation
    -- -------------------------------------------------------------------------
    r1 := pg_temp.sqlstate_of(format($s$
        INSERT INTO experiences (user_id, company, role, start_date) VALUES (%1$s, 'Vis Co', 'Dev', '2024-01-01');
        INSERT INTO educations (user_id, institution, degree, start_date) VALUES (%1$s, 'Vis U', 'BSc', '2018-01-01');
        INSERT INTO certifications (user_id, name, issuing_organization, issue_date) VALUES (%1$s, 'Vis Cert', 'Vis Org', '2024-01-01');
        INSERT INTO languages (user_id, language, proficiency) VALUES (%1$s, 'Vislang', 'fluent');
    $s$, a_user));

    IF r1 = '00000' THEN
      BEGIN
        EXECUTE format($s$
            SELECT string_agg(t || '=' || v, ' ' ORDER BY t) FROM (
                SELECT 'certifications' t, visibility_level::text v FROM certifications WHERE user_id = %1$s
                UNION ALL SELECT 'educations', visibility_level FROM educations WHERE user_id = %1$s
                UNION ALL SELECT 'experiences', visibility_level FROM experiences WHERE user_id = %1$s
                UNION ALL SELECT 'languages', visibility_level FROM languages WHERE user_id = %1$s
            ) x
        $s$, a_user) INTO v_text;
      EXCEPTION WHEN OTHERS THEN
        v_text := SQLSTATE || ' ' || SQLERRM;
      END;
    ELSE
        v_text := r1;
    END IF;

    r2 := pg_temp.sqlstate_of(format(
        'UPDATE experiences SET visibility_level = ''secret'' WHERE user_id = %s', a_user));
    r3 := pg_temp.sqlstate_of(format(
        'UPDATE languages SET visibility_level = ''secret'' WHERE user_id = %s', a_user));

    IF v_text = 'certifications=private educations=private experiences=private languages=private'
       AND left(r2, 5) = '23514' AND left(r3, 5) = '23514' THEN
        passed_count := passed_count + 1;
        RAISE NOTICE '  [PASS] Test 5: Evidence tables default to private; invalid visibility rejected.';
    ELSE
        failed_count := failed_count + 1;
        RAISE WARNING '  [FAIL] Test 5: Defaults [%], invalid values [%] / [%]', v_text, r2, r3;
    END IF;

    -- -------------------------------------------------------------------------
    -- TEST 6: Trigger functions pin their search_path
    -- -------------------------------------------------------------------------
    SELECT string_agg(p.proname || '=' || coalesce(array_to_string(p.proconfig, ','), 'unset'), ' ' ORDER BY p.proname)
    INTO v_text
    FROM pg_proc p
    WHERE p.pronamespace = 'career'::regnamespace
      AND p.proname IN ('prevent_project_hierarchy_cycle', 'update_updated_at_column');

    IF v_text = 'prevent_project_hierarchy_cycle=search_path=career, pg_temp update_updated_at_column=search_path=career, pg_temp' THEN
        passed_count := passed_count + 1;
        RAISE NOTICE '  [PASS] Test 6: Trigger functions pin search_path.';
    ELSE
        failed_count := failed_count + 1;
        RAISE WARNING '  [FAIL] Test 6: Got [%]', v_text;
    END IF;

    -- -------------------------------------------------------------------------
    -- TEST 7: Same-user links still work
    -- -------------------------------------------------------------------------
    r1 := pg_temp.sqlstate_of(format(
        'INSERT INTO pillars_projects (user_id, pillar_id, project_id) VALUES (%s, %s, %s)',
        a_user, a_pillar, a_project));
    r2 := pg_temp.sqlstate_of(format(
        'INSERT INTO master_paths_pillars (user_id, master_career_path_id, pillar_id) VALUES (%s, %s, %s)',
        a_user, a_path, a_pillar));
    r3 := pg_temp.sqlstate_of(format(
        'INSERT INTO projects (id, user_id, parent_id, title, start_date) VALUES (''f9100000-0000-0000-0000-0000000000a2'', %s, %s, ''A Child'', ''2025-01-01'')',
        a_user, a_project));
    IF r1 = '00000' AND r2 = '00000' AND r3 = '00000' THEN
        passed_count := passed_count + 1;
        RAISE NOTICE '  [PASS] Test 7: Same-user pin, composition and parent link accepted.';
    ELSE
        failed_count := failed_count + 1;
        RAISE WARNING '  [FAIL] Test 7: Got [%] / [%] / [%]', r1, r2, r3;
    END IF;

    -- -------------------------------------------------------------------------
    -- TEST 8: Deleting a project still cascades to its children and pins
    -- -------------------------------------------------------------------------
    r1 := pg_temp.sqlstate_of(format('DELETE FROM projects WHERE id = %s', a_project));
    EXECUTE format($s$
        SELECT (SELECT count(*) FROM projects WHERE id = 'f9100000-0000-0000-0000-0000000000a2')
             + (SELECT count(*) FROM pillars_projects WHERE project_id = %s)
    $s$, a_project) INTO v_count;
    IF r1 = '00000' AND v_count = 0 THEN
        passed_count := passed_count + 1;
        RAISE NOTICE '  [PASS] Test 8: Project delete cascades to child project and pillar pin.';
    ELSE
        failed_count := failed_count + 1;
        RAISE WARNING '  [FAIL] Test 8: Delete [%], leftover rows %', r1, v_count;
    END IF;

    -- -------------------------------------------------------------------------
    -- FINAL SUMMARY
    -- -------------------------------------------------------------------------
    RAISE NOTICE '=======================================================';
    RAISE NOTICE '🏁 INTEGRITY TEST SUITE COMPLETE: % Passed, % Failed', passed_count, failed_count;
    RAISE NOTICE '=======================================================';

    IF failed_count > 0 THEN
        RAISE EXCEPTION 'Integrity test suite failed with % failures.', failed_count;
    END IF;
END $$;

ROLLBACK;
