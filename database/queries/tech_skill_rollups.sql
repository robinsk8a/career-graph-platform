-- =============================================================================
-- BOTTOM-UP EVIDENCE ROLLUPS FOR COMPOUND SYSTEMS (PRIVACY-AWARE)
-- Target Engine: PostgreSQL 18
--
-- Parameters:
--   :root_project_id  UUID of the root (or any sub-node) to roll up from
--   :audience         'owner'  = the user's own dashboard (every node counts)
--                     'shared' = someone opening the owner's share link (public + unlisted)
--                     'public' = public pages and recruiter search (public only)
--                     Any other value behaves like 'public' (fails closed).
--
-- Privacy rule: a node the audience cannot see cuts off its WHOLE branch.
-- The recursion stops there, so visible sub-projects nested under a hidden
-- system never surface (they would reveal the hidden work).
-- A root the audience cannot see returns no rows.
-- Tests: database/tests/test_query_fixes.sql
-- =============================================================================

-- Roll Up Technologies Used Across an Entire Project Tree Hierarchy
WITH RECURSIVE project_nodes AS (
    SELECT p.id
    FROM career.projects p
    WHERE p.id = :root_project_id
      AND (:'audience' = 'owner' OR p.visibility_level = 'public' OR (:'audience' = 'shared' AND p.visibility_level = 'unlisted'))
    UNION ALL
    SELECT c.id
    FROM career.projects c
    JOIN project_nodes pn ON c.parent_id = pn.id
    WHERE (:'audience' = 'owner' OR c.visibility_level = 'public' OR (:'audience' = 'shared' AND c.visibility_level = 'unlisted'))
)
SELECT
    t.id AS technology_id,
    t.name AS technology_name,
    t.slug AS technology_slug,
    t.category AS technology_category,
    t.icon_url,
    ROUND(AVG(pt.tech_relevance_weight), 1) AS avg_relevance_weight,
    MAX(pt.tech_mastery_level) AS max_mastery_level,
    COUNT(DISTINCT pn.id) AS subprojects_count
FROM project_nodes pn
JOIN career.projects_technologies pt ON pt.project_id = pn.id
JOIN career.technologies t ON pt.technology_id = t.id
GROUP BY t.id, t.name, t.slug, t.category, t.icon_url
ORDER BY avg_relevance_weight DESC, max_mastery_level DESC;

-- Roll Up Skills Demonstrated Across an Entire Project Tree Hierarchy
WITH RECURSIVE project_nodes AS (
    SELECT p.id
    FROM career.projects p
    WHERE p.id = :root_project_id
      AND (:'audience' = 'owner' OR p.visibility_level = 'public' OR (:'audience' = 'shared' AND p.visibility_level = 'unlisted'))
    UNION ALL
    SELECT c.id
    FROM career.projects c
    JOIN project_nodes pn ON c.parent_id = pn.id
    WHERE (:'audience' = 'owner' OR c.visibility_level = 'public' OR (:'audience' = 'shared' AND c.visibility_level = 'unlisted'))
)
SELECT
    s.id AS skill_id,
    s.name AS skill_name,
    s.slug AS skill_slug,
    s.category AS skill_category,
    ROUND(AVG(ps.skill_relevance_weight), 1) AS avg_relevance_weight,
    MAX(ps.skill_mastery_level) AS max_mastery_level,
    COUNT(DISTINCT pn.id) AS subprojects_count
FROM project_nodes pn
JOIN career.projects_skills ps ON ps.project_id = pn.id
JOIN career.skills s ON ps.skill_id = s.id
GROUP BY s.id, s.name, s.slug, s.category
ORDER BY avg_relevance_weight DESC, max_mastery_level DESC;
