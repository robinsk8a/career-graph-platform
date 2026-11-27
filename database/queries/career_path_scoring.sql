-- =============================================================================
-- PROFESSIONAL PILLAR & MASTER CAREER PATH SCORING QUERIES
-- Target Engine: PostgreSQL 18
-- Description: Recruiter-optimized scoring queries providing:
--              1. Pillar-Level Technology Alignment (Domain Depth)
--              2. Pillar-Level Skill Alignment (Domain Depth)
--              3. Master Career Path Composite Rollup Scores (Cross-Discipline Radar)
--              4. Recruiter "6-Second Scan" Executive Summary Card
--              5. Share link resolution (token -> the one path it opens)
--
-- Scoring conventions (shared by recipes 1-3):
--   * Evidence of one item on one project = relevance_weight (1-10) x mastery (1-5),
--     so a single piece of evidence scores 1-50.
--   * Unrated mastery (NULL) counts as the neutral value 3 instead of vanishing.
--     Recipes 1-2 report how many evidence rows were unrated so the UI can ask
--     the user to rate them. (The neutral value moves to career.scoring_params
--     when that table is introduced; see the Match System Tech Spec.)
--   * Audience (:audience) decides what counts (privacy shield):
--       'owner'  -> everything (the user's own dashboard)
--       'shared' -> public + unlisted (someone opening the owner's share link)
--       'public' -> public only (public pages, recruiter search)
--     Any other value behaves like 'public', so a typo fails closed.
--   * A share link opens only its own path (recipe 5 -> recipe 4 :path_id).
--     Set \set path_id '' for the primary path; 'shared' always needs a path.
--   * Tests: database/tests/test_query_fixes.sql
-- =============================================================================

-- =============================================================================
-- RECIPE 1: PILLAR TECHNOLOGY COMPETENCY SCORE
-- For each technology attached to a pillar, sums the user's evidence across all
-- of their non-private projects and counts the projects that actually use it.
-- =============================================================================
SELECT
    pp.id AS pillar_id,
    pp.title AS pillar_title,
    t.id AS technology_id,
    t.name AS technology_name,
    ptbl.importance_weight AS target_importance,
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
     AND (:'audience' = 'owner' OR p.visibility_level = 'public' OR (:'audience' = 'shared' AND p.visibility_level = 'unlisted')) -- Privacy shield by audience
) ON pt.technology_id = t.id
 AND p.user_id = pp.user_id
WHERE pp.id = :pillar_id
  AND (:'audience' = 'owner' OR pp.visibility_level = 'public' OR (:'audience' = 'shared' AND pp.visibility_level = 'unlisted'))
GROUP BY pp.id, pp.title, t.id, t.name, ptbl.importance_weight
ORDER BY target_importance DESC, total_evidence_score DESC;


-- =============================================================================
-- RECIPE 2: PILLAR SKILL COMPETENCY SCORE
-- Same as recipe 1 for soft skills & methodologies.
-- =============================================================================
SELECT
    pp.id AS pillar_id,
    pp.title AS pillar_title,
    s.id AS skill_id,
    s.name AS skill_name,
    psbl.importance_weight AS target_importance,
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
     AND (:'audience' = 'owner' OR p.visibility_level = 'public' OR (:'audience' = 'shared' AND p.visibility_level = 'unlisted')) -- Privacy shield by audience
) ON ps.skill_id = s.id
 AND p.user_id = pp.user_id
WHERE pp.id = :pillar_id
  AND (:'audience' = 'owner' OR pp.visibility_level = 'public' OR (:'audience' = 'shared' AND pp.visibility_level = 'unlisted'))
GROUP BY pp.id, pp.title, s.id, s.name, psbl.importance_weight
ORDER BY target_importance DESC, total_evidence_score DESC;


-- =============================================================================
-- RECIPE 3: COMPOSITE MASTER CAREER PATH RADAR ROLLUP
-- Scores each pillar of a master career path on the pillar's OWN technologies:
--   best evidence per pillar technology (from the pillar's non-private projects),
--   averaged with the pillar's importance_weight; technologies with no evidence
--   count as 0. Scale: 0-50. Then weighted by the path's emphasis_weight.
--   Pillars the audience cannot see are left out of the radar.
-- Used to render the recruiter "Pillar Balance / Competency Radar" graph.
-- =============================================================================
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
         AND (:'audience' = 'owner' OR p.visibility_level = 'public' OR (:'audience' = 'shared' AND p.visibility_level = 'unlisted'))
        JOIN career.projects_technologies pt ON pt.project_id = p.id
    ) ON pp_proj.pillar_id = ptl.pillar_id
     AND pt.technology_id = ptl.technology_id
    WHERE mpp.master_career_path_id = :master_career_path_id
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
    mcp.id AS master_career_path_id,
    mcp.title AS master_title,
    pp.id AS pillar_id,
    pp.title AS pillar_title,
    mpp.emphasis_weight,
    mpp.sort_order AS pillar_display_order,
    ROUND(COALESCE(ps.raw_score, 0), 1) AS raw_pillar_score,
    ROUND(COALESCE(ps.raw_score, 0) * (mpp.emphasis_weight / 10.0), 1) AS weighted_composite_score,
    (
        SELECT COUNT(*)
        FROM career.pillars_projects x
        JOIN career.projects p2
          ON p2.id = x.project_id
         AND (:'audience' = 'owner' OR p2.visibility_level = 'public' OR (:'audience' = 'shared' AND p2.visibility_level = 'unlisted'))
        WHERE x.pillar_id = pp.id
    ) AS visible_projects_count
FROM career.master_career_paths mcp
JOIN career.master_paths_pillars mpp ON mpp.master_career_path_id = mcp.id
JOIN career.professional_pillars pp ON mpp.pillar_id = pp.id
LEFT JOIN pillar_scores ps ON ps.pillar_id = pp.id
WHERE mcp.id = :master_career_path_id
  AND (:'audience' = 'owner' OR mcp.visibility_level = 'public' OR (:'audience' = 'shared' AND mcp.visibility_level = 'unlisted'))
  AND (:'audience' = 'owner' OR pp.visibility_level = 'public' OR (:'audience' = 'shared' AND pp.visibility_level = 'unlisted'))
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
    CASE WHEN :'audience' = 'owner' THEN mcp.share_token END AS share_token, -- the key to unlisted content: owner only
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
          AND (:'audience' = 'owner' OR pp2.visibility_level = 'public' OR (:'audience' = 'shared' AND pp2.visibility_level = 'unlisted'))
    ) AS pillars_summary
FROM career.users u
JOIN career.master_career_paths mcp ON mcp.user_id = u.id
 AND ((NULLIF(:'path_id', '') IS NULL AND mcp.is_primary = TRUE AND :'audience' <> 'shared') -- primary path, never for a share link
      OR mcp.id = NULLIF(:'path_id', '')::uuid)                                              -- the path a share token opens (recipe 5)
WHERE u.username = :username
  AND (:'audience' = 'owner' OR u.is_active) -- inactive users are visible to their owner only
  AND (:'audience' = 'owner' OR mcp.visibility_level = 'public' OR (:'audience' = 'shared' AND mcp.visibility_level = 'unlisted'));

-- =============================================================================
-- RECIPE 5: SHARE LINK -> THE ONE CAREER PATH IT OPENS
-- Run before recipe 4 for a share link: the server resolves the token, and if a
-- path comes back, runs recipe 4 with audience 'shared' and that :path_id.
-- No row means the token opens nothing: use audience 'public' and the primary
-- path instead. Private paths and inactive users never resolve.
-- =============================================================================
SELECT mcp.id AS master_career_path_id
FROM career.users u
JOIN career.master_career_paths mcp ON mcp.user_id = u.id
WHERE u.username = :username
  AND mcp.share_token = :'share_token'
  AND u.is_active
  AND mcp.visibility_level IN ('public', 'unlisted');
