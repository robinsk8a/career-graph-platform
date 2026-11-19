-- =============================================================================
-- RECURSIVE PROJECT HIERARCHY TREE QUERIES
-- Target Engine: PostgreSQL 18
--
-- Parameters:
--   :root_project_id  UUID of the root (or any sub-node) to traverse from
--   :audience         'owner'  = the user's own dashboard (every node)
--                     'shared' = someone opening the owner's share link (public + unlisted)
--                     'public' = public pages and recruiter search (public only)
--                     Any other value behaves like 'public' (fails closed).
--
-- Privacy rule: a node the audience cannot see cuts off its WHOLE branch, so
-- neither the hidden node nor its title (inside breadcrumbs) nor its children
-- are returned. A root the audience cannot see returns no rows.
-- Tests: database/tests/test_query_fixes.sql
-- =============================================================================

-- Traverse Full Project Tree with Breadcrumbs & Path IDs from any root or sub-node
WITH RECURSIVE project_tree AS (
    SELECT
        p.id,
        p.user_id,
        p.parent_id,
        p.title,
        p.description,
        p.project_type,
        p.display_mode,
        p.visibility_level,
        p.sort_order,
        p.is_current,
        p.start_date,
        p.end_date,
        1 AS depth,
        ARRAY[p.title]::TEXT[] AS breadcrumbs,
        ARRAY[p.id]::UUID[] AS path_ids
    FROM career.projects p
    WHERE p.id = :root_project_id
      AND (:'audience' = 'owner' OR p.visibility_level = 'public' OR (:'audience' = 'shared' AND p.visibility_level = 'unlisted'))

    UNION ALL

    SELECT
        c.id,
        c.user_id,
        c.parent_id,
        c.title,
        c.description,
        c.project_type,
        c.display_mode,
        c.visibility_level,
        c.sort_order,
        c.is_current,
        c.start_date,
        c.end_date,
        pt.depth + 1,
        pt.breadcrumbs || c.title,
        pt.path_ids || c.id
    FROM career.projects c
    JOIN project_tree pt ON c.parent_id = pt.id
    WHERE (:'audience' = 'owner' OR c.visibility_level = 'public' OR (:'audience' = 'shared' AND c.visibility_level = 'unlisted'))
)
SELECT * FROM project_tree
ORDER BY depth ASC, sort_order ASC;
