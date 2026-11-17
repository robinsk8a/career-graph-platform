-- =============================================================================
-- BOTTOM-UP EVIDENCE ROLLUPS FOR COMPOUND SYSTEMS (PRIVACY-AWARE)
-- Target Engine: PostgreSQL 18
--
-- Parameters:
--   :root_project_id  UUID of the root (or any sub-node) to roll up from
--   :include_private  true  = owner's own dashboard (every node counts)
--                     false = public / recruiter views
--
-- Privacy rule: in public views a private node cuts off its WHOLE branch.
-- The recursion stops at private nodes, so public sub-projects nested under
-- a private system never surface (they would reveal the private work).
-- A private root returns no rows in public views.
-- Tests: database/tests/test_query_fixes.sql
-- =============================================================================

-- Roll Up Technologies Used Across an Entire Project Tree Hierarchy
WITH RECURSIVE project_nodes AS (
    SELECT p.id
    FROM career.projects p
    WHERE p.id = :root_project_id
      AND (:include_private OR p.visibility_level != 'private')
    UNION ALL
    SELECT c.id
    FROM career.projects c
    JOIN project_nodes pn ON c.parent_id = pn.id
    WHERE (:include_private OR c.visibility_level != 'private')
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
      AND (:include_private OR p.visibility_level != 'private')
    UNION ALL
    SELECT c.id
    FROM career.projects c
    JOIN project_nodes pn ON c.parent_id = pn.id
    WHERE (:include_private OR c.visibility_level != 'private')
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
