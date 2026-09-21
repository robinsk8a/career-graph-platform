-- =============================================================================
-- BOTTOM-UP EVIDENCE ROLLUPS FOR COMPOUND SYSTEMS (PRIVACY-AWARE)
-- Target Engine: PostgreSQL 18
-- =============================================================================

-- Roll Up Technologies Used Across an Entire Project Tree Hierarchy
-- (Optionally filtered by visibility_level to preserve NDA confidentiality)
WITH RECURSIVE project_nodes AS (
    SELECT id, visibility_level FROM career.projects WHERE id = :root_project_id
    UNION ALL
    SELECT p.id, p.visibility_level FROM career.projects p
    JOIN project_nodes pn ON p.parent_id = pn.id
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
WHERE pn.visibility_level != 'private' -- Omit confidential sub-components in public rollups
GROUP BY t.id, t.name, t.slug, t.category, t.icon_url
ORDER BY avg_relevance_weight DESC, max_mastery_level DESC;

-- Roll Up Skills Demonstrated Across an Entire Project Tree Hierarchy
WITH RECURSIVE project_nodes AS (
    SELECT id, visibility_level FROM career.projects WHERE id = :root_project_id
    UNION ALL
    SELECT p.id, p.visibility_level FROM career.projects p
    JOIN project_nodes pn ON p.parent_id = pn.id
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
WHERE pn.visibility_level != 'private' -- Omit confidential sub-components
GROUP BY s.id, s.name, s.slug, s.category
ORDER BY avg_relevance_weight DESC, max_mastery_level DESC;
