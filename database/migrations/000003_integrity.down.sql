-- =============================================================================
-- MIGRATION 000003: INTEGRITY (DOWN)
-- Restores the 000002 state. Drops the new visibility columns (their values
-- are lost) and the user_id columns on the two linking tables.
-- =============================================================================

BEGIN;

SET LOCAL search_path TO career, public;

-- 4. Trigger functions
ALTER FUNCTION update_updated_at_column()        RESET search_path;
ALTER FUNCTION prevent_project_hierarchy_cycle() RESET search_path;

-- 3. Visibility on evidence tables
ALTER TABLE experiences    DROP COLUMN visibility_level;
ALTER TABLE educations     DROP COLUMN visibility_level;
ALTER TABLE certifications DROP COLUMN visibility_level;
ALTER TABLE languages      DROP COLUMN visibility_level;

-- 2. share_token back to a plain index
ALTER TABLE master_career_paths DROP CONSTRAINT master_career_paths_share_token_unique;
CREATE INDEX idx_master_career_paths_share_token ON master_career_paths (share_token);

-- 1c. Career path <-> pillar composition
ALTER TABLE master_paths_pillars
    DROP CONSTRAINT master_paths_pillars_path_same_user_fkey,
    DROP CONSTRAINT master_paths_pillars_pillar_same_user_fkey,
    ADD CONSTRAINT master_paths_pillars_master_career_path_id_fkey
        FOREIGN KEY (master_career_path_id) REFERENCES master_career_paths (id) ON DELETE CASCADE,
    ADD CONSTRAINT master_paths_pillars_pillar_id_fkey
        FOREIGN KEY (pillar_id) REFERENCES professional_pillars (id) ON DELETE CASCADE,
    DROP COLUMN user_id;

-- 1b. Pillar <-> project pins
ALTER TABLE pillars_projects
    DROP CONSTRAINT pillars_projects_pillar_same_user_fkey,
    DROP CONSTRAINT pillars_projects_project_same_user_fkey,
    ADD CONSTRAINT pillars_projects_pillar_id_fkey
        FOREIGN KEY (pillar_id) REFERENCES professional_pillars (id) ON DELETE CASCADE,
    ADD CONSTRAINT pillars_projects_project_id_fkey
        FOREIGN KEY (project_id) REFERENCES projects (id) ON DELETE CASCADE,
    DROP COLUMN user_id;

-- 1a. Parent project
ALTER TABLE projects
    DROP CONSTRAINT projects_parent_same_user_fkey,
    ADD CONSTRAINT projects_parent_id_fkey
        FOREIGN KEY (parent_id) REFERENCES projects (id) ON DELETE CASCADE;

-- Referenceable pairs
ALTER TABLE master_career_paths  DROP CONSTRAINT master_career_paths_id_user_unique;
ALTER TABLE professional_pillars DROP CONSTRAINT professional_pillars_id_user_unique;
ALTER TABLE projects             DROP CONSTRAINT projects_id_user_unique;

COMMIT;
