-- =============================================================================
-- MIGRATION 000003: INTEGRITY (UP)
-- Schema: career
-- Database Engine: PostgreSQL 18
-- Description: Integrity gaps found in the 2026-11-24 review.
--   1. Links cannot cross users: a pillar can only pin its owner's projects,
--      a career path can only include its owner's pillars, and a project's
--      parent must belong to the same user. Enforced with composite foreign
--      keys on (id, user_id), so no trigger or application code can skip it.
--   2. share_token is unique (it is the key to unlisted content).
--   3. experiences, educations, certifications and languages get a
--      visibility_level, defaulting to 'private' like every other item
--      (migration 000002). Needed before evidence from these tables can be
--      scored per audience.
--   4. Trigger functions pin their search_path, so they cannot break or read
--      the wrong table when a client connects with a different search_path.
--
-- If existing data already links across users, adding the foreign keys fails
-- and the whole migration rolls back: fix the data first, never the check.
-- =============================================================================

BEGIN;

SET LOCAL search_path TO career, public;

-- -----------------------------------------------------------------------------
-- 1. LINKS CANNOT CROSS USERS
-- -----------------------------------------------------------------------------

-- Referenceable (id, user_id) pairs for the composite foreign keys
ALTER TABLE projects            ADD CONSTRAINT projects_id_user_unique            UNIQUE (id, user_id);
ALTER TABLE professional_pillars ADD CONSTRAINT professional_pillars_id_user_unique UNIQUE (id, user_id);
ALTER TABLE master_career_paths ADD CONSTRAINT master_career_paths_id_user_unique UNIQUE (id, user_id);

-- 1a. Parent project must belong to the same user.
-- A root project (parent_id NULL) is not checked (MATCH SIMPLE).
ALTER TABLE projects
    DROP CONSTRAINT projects_parent_id_fkey,
    ADD CONSTRAINT projects_parent_same_user_fkey
        FOREIGN KEY (parent_id, user_id) REFERENCES projects (id, user_id) ON DELETE CASCADE;

-- 1b. Pillar <-> project pins carry the owner, and both sides must match it.
ALTER TABLE pillars_projects ADD COLUMN user_id UUID;

UPDATE pillars_projects pp
SET user_id = p.user_id
FROM professional_pillars p
WHERE p.id = pp.pillar_id;

ALTER TABLE pillars_projects
    ALTER COLUMN user_id SET NOT NULL,
    DROP CONSTRAINT pillars_projects_pillar_id_fkey,
    DROP CONSTRAINT pillars_projects_project_id_fkey,
    ADD CONSTRAINT pillars_projects_pillar_same_user_fkey
        FOREIGN KEY (pillar_id, user_id) REFERENCES professional_pillars (id, user_id) ON DELETE CASCADE,
    ADD CONSTRAINT pillars_projects_project_same_user_fkey
        FOREIGN KEY (project_id, user_id) REFERENCES projects (id, user_id) ON DELETE CASCADE;

-- 1c. Career path <-> pillar composition carries the owner, and both sides must match it.
ALTER TABLE master_paths_pillars ADD COLUMN user_id UUID;

UPDATE master_paths_pillars mpp
SET user_id = m.user_id
FROM master_career_paths m
WHERE m.id = mpp.master_career_path_id;

ALTER TABLE master_paths_pillars
    ALTER COLUMN user_id SET NOT NULL,
    DROP CONSTRAINT master_paths_pillars_master_career_path_id_fkey,
    DROP CONSTRAINT master_paths_pillars_pillar_id_fkey,
    ADD CONSTRAINT master_paths_pillars_path_same_user_fkey
        FOREIGN KEY (master_career_path_id, user_id) REFERENCES master_career_paths (id, user_id) ON DELETE CASCADE,
    ADD CONSTRAINT master_paths_pillars_pillar_same_user_fkey
        FOREIGN KEY (pillar_id, user_id) REFERENCES professional_pillars (id, user_id) ON DELETE CASCADE;

-- The existing reverse indexes (idx_pillars_projects_project_id,
-- idx_master_paths_pillars_pillar_id) lead with the referencing column, so
-- they still serve the cascade lookups of the new composite keys.

-- -----------------------------------------------------------------------------
-- 2. share_token IS UNIQUE
-- -----------------------------------------------------------------------------
DROP INDEX idx_master_career_paths_share_token;
ALTER TABLE master_career_paths
    ADD CONSTRAINT master_career_paths_share_token_unique UNIQUE (share_token);

-- -----------------------------------------------------------------------------
-- 3. VISIBILITY ON THE REMAINING EVIDENCE TABLES (private by default)
-- -----------------------------------------------------------------------------
ALTER TABLE experiences    ADD COLUMN visibility_level visibility_type NOT NULL DEFAULT 'private';
ALTER TABLE educations     ADD COLUMN visibility_level visibility_type NOT NULL DEFAULT 'private';
ALTER TABLE certifications ADD COLUMN visibility_level visibility_type NOT NULL DEFAULT 'private';
ALTER TABLE languages      ADD COLUMN visibility_level visibility_type NOT NULL DEFAULT 'private';

-- -----------------------------------------------------------------------------
-- 4. TRIGGER FUNCTIONS PIN THEIR search_path
-- -----------------------------------------------------------------------------
ALTER FUNCTION update_updated_at_column()        SET search_path = career, pg_temp;
ALTER FUNCTION prevent_project_hierarchy_cycle() SET search_path = career, pg_temp;

COMMIT;
