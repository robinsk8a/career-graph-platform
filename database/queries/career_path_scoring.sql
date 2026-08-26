-- =============================================================================
-- CAREER PATH SCORING & PERSONA AGGREGATION QUERIES
-- Target Engine: PostgreSQL 18
-- =============================================================================

-- Calculate Technology Alignment Score for a Career Path
SELECT 
    cp.id AS career_path_id,
    cp.title AS career_path_title,
    t.id AS technology_id,
    t.name AS technology_name,
    cpt.importance_weight AS target_importance,
    COALESCE(SUM(pt.tech_relevance_weight * pt.tech_mastery_level), 0) AS total_evidence_score,
    COUNT(DISTINCT p.id) AS supporting_projects_count
FROM career.career_paths cp
JOIN career.career_paths_technologies cpt ON cpt.career_path_id = cp.id
JOIN career.technologies t ON cpt.technology_id = t.id
LEFT JOIN career.projects p ON p.user_id = cp.user_id
LEFT JOIN career.projects_technologies pt ON pt.project_id = p.id AND pt.technology_id = t.id
WHERE cp.id = :career_path_id
GROUP BY cp.id, cp.title, t.id, t.name, cpt.importance_weight
ORDER BY target_importance DESC, total_evidence_score DESC;

-- Calculate Skill Alignment Score for a Career Path
SELECT 
    cp.id AS career_path_id,
    cp.title AS career_path_title,
    s.id AS skill_id,
    s.name AS skill_name,
    cps.importance_weight AS target_importance,
    COALESCE(SUM(ps.skill_relevance_weight * ps.skill_mastery_level), 0) AS total_evidence_score,
    COUNT(DISTINCT p.id) AS supporting_projects_count
FROM career.career_paths cp
JOIN career.career_paths_skills cps ON cps.career_path_id = cp.id
JOIN career.skills s ON cps.skill_id = s.id
LEFT JOIN career.projects p ON p.user_id = cp.user_id
LEFT JOIN career.projects_skills ps ON ps.project_id = p.id AND ps.skill_id = s.id
WHERE cp.id = :career_path_id
GROUP BY cp.id, cp.title, s.id, s.name, cps.importance_weight
ORDER BY target_importance DESC, total_evidence_score DESC;
