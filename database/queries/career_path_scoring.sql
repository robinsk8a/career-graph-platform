-- =============================================================================
-- PROFESSIONAL PILLAR & MASTER CAREER PATH SCORING QUERIES
-- Target Engine: PostgreSQL 18
-- Description: Recruiter-optimized scoring queries providing:
--              1. Pillar-Level Technology Alignment (Domain Depth)
--              2. Pillar-Level Skill Alignment (Domain Depth)
--              3. Master Career Path Composite Rollup Scores (Cross-Discipline Radar)
--              4. Recruiter "6-Second Scan" Executive Summary Card
-- =============================================================================

-- =============================================================================
-- RECIPE 1: PILLAR TECHNOLOGY COMPETENCY SCORE
-- Calculates evidence score for technologies within a specific pillar,
-- honoring privacy thresholds (omits private projects in recruiter/public context).
-- =============================================================================
SELECT 
    pp.id AS pillar_id,
    pp.title AS pillar_title,
    t.id AS technology_id,
    t.name AS technology_name,
    ptbl.importance_weight AS target_importance,
    COALESCE(SUM(pt.tech_relevance_weight * pt.tech_mastery_level), 0) AS total_evidence_score,
    COUNT(DISTINCT p.id) AS supporting_projects_count
FROM career.professional_pillars pp
JOIN career.pillars_technologies ptbl ON ptbl.pillar_id = pp.id
JOIN career.technologies t ON ptbl.technology_id = t.id
LEFT JOIN career.projects p ON p.user_id = pp.user_id 
    AND p.visibility_level != 'private' -- Privacy shield: omit private enterprise projects
LEFT JOIN career.projects_technologies pt ON pt.project_id = p.id AND pt.technology_id = t.id
WHERE pp.id = :pillar_id
GROUP BY pp.id, pp.title, t.id, t.name, ptbl.importance_weight
ORDER BY target_importance DESC, total_evidence_score DESC;


-- =============================================================================
-- RECIPE 2: PILLAR SKILL COMPETENCY SCORE
-- Calculates evidence score for soft skills & methodologies within a pillar.
-- =============================================================================
SELECT 
    pp.id AS pillar_id,
    pp.title AS pillar_title,
    s.id AS skill_id,
    s.name AS skill_name,
    psbl.importance_weight AS target_importance,
    COALESCE(SUM(ps.skill_relevance_weight * ps.skill_mastery_level), 0) AS total_evidence_score,
    COUNT(DISTINCT p.id) AS supporting_projects_count
FROM career.professional_pillars pp
JOIN career.pillars_skills psbl ON psbl.pillar_id = pp.id
JOIN career.skills s ON psbl.skill_id = s.id
LEFT JOIN career.projects p ON p.user_id = pp.user_id
    AND p.visibility_level != 'private' -- Privacy shield
LEFT JOIN career.projects_skills ps ON ps.project_id = p.id AND ps.skill_id = s.id
WHERE pp.id = :pillar_id
GROUP BY pp.id, pp.title, s.id, s.name, psbl.importance_weight
ORDER BY target_importance DESC, total_evidence_score DESC;


-- =============================================================================
-- RECIPE 3: COMPOSITE MASTER CAREER PATH RADAR ROLLUP
-- Rolls up competency scores across all composed pillars weighted by emphasis_weight.
-- Used to render the recruiter "Pillar Balance / Competency Radar" graph.
-- =============================================================================
SELECT 
    mcp.id AS master_career_path_id,
    mcp.title AS master_title,
    pp.id AS pillar_id,
    pp.title AS pillar_title,
    mpp.emphasis_weight,
    mpp.sort_order AS pillar_display_order,
    COALESCE(
        ROUND(
            AVG(pt.tech_relevance_weight * pt.tech_mastery_level), 
            1
        ), 0.0
    ) AS raw_pillar_score,
    COALESCE(
        ROUND(
            (AVG(pt.tech_relevance_weight * pt.tech_mastery_level) * (mpp.emphasis_weight / 10.0)),
            1
        ), 0.0
    ) AS weighted_composite_score,
    COUNT(DISTINCT p.id) AS public_projects_count
FROM career.master_career_paths mcp
JOIN career.master_paths_pillars mpp ON mpp.master_career_path_id = mcp.id
JOIN career.professional_pillars pp ON mpp.pillar_id = pp.id
LEFT JOIN career.pillars_projects pp_proj ON pp_proj.pillar_id = pp.id
LEFT JOIN career.projects p ON pp_proj.project_id = p.id 
    AND p.visibility_level != 'private'
LEFT JOIN career.projects_technologies pt ON pt.project_id = p.id
WHERE mcp.id = :master_career_path_id
GROUP BY mcp.id, mcp.title, pp.id, pp.title, mpp.emphasis_weight, mpp.sort_order
ORDER BY mpp.sort_order ASC;


-- =============================================================================
-- RECIPE 4: RECRUITER 6-SECOND EXECUTIVE SUMMARY SCAN
-- Single fast query to render the hero profile card with primary title,
-- verified pillar badges, and top 5 flagship technologies.
-- =============================================================================
SELECT 
    u.id AS user_id,
    u.full_name,
    u.username,
    u.avatar_url,
    mcp.title AS hybrid_job_title,
    mcp.headline,
    mcp.share_token,
    (
        SELECT jsonb_agg(
            jsonb_build_object(
                'pillar_id', pp2.id,
                'title', pp2.title,
                'emphasis', mpp2.emphasis_weight,
                'sort_order', mpp2.sort_order
            ) ORDER BY mpp2.sort_order ASC
        )
        FROM career.master_paths_pillars mpp2
        JOIN career.professional_pillars pp2 ON mpp2.pillar_id = pp2.id
        WHERE mpp2.master_career_path_id = mcp.id
    ) AS pillars_summary
FROM career.users u
JOIN career.master_career_paths mcp ON mcp.user_id = u.id AND mcp.is_primary = TRUE
WHERE u.username = :username;
