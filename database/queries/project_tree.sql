-- =============================================================================
-- RECURSIVE PROJECT HIERARCHY TREE QUERIES
-- Target Engine: PostgreSQL 18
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
        p.sort_order,
        p.is_current,
        p.start_date,
        p.end_date,
        1 AS depth,
        ARRAY[p.title]::TEXT[] AS breadcrumbs,
        ARRAY[p.id]::UUID[] AS path_ids
    FROM career.projects p
    WHERE p.id = :root_project_id

    UNION ALL

    SELECT 
        c.id,
        c.user_id,
        c.parent_id,
        c.title,
        c.description,
        c.project_type,
        c.display_mode,
        c.sort_order,
        c.is_current,
        c.start_date,
        c.end_date,
        pt.depth + 1,
        pt.breadcrumbs || c.title,
        pt.path_ids || c.id
    FROM career.projects c
    JOIN project_tree pt ON c.parent_id = pt.id
)
SELECT * FROM project_tree
ORDER BY depth ASC, sort_order ASC;
