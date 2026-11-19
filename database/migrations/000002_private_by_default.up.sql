-- =============================================================================
-- MIGRATION 000002: PRIVATE BY DEFAULT (UP)
-- Schema: career
-- Database Engine: PostgreSQL 18
-- Description: New items start as 'private' until the user chooses to share
--              them. Existing rows keep their current visibility.
--
-- Visibility model (Match System Tech Spec, option B):
--   public   -> everyone, including public profile pages and recruiter search
--   unlisted -> only people opening the owner's share link
--   private  -> only the owner
-- =============================================================================

BEGIN;

ALTER TABLE career.projects            ALTER COLUMN visibility_level SET DEFAULT 'private';
ALTER TABLE career.publications        ALTER COLUMN visibility_level SET DEFAULT 'private';
ALTER TABLE career.professional_pillars ALTER COLUMN visibility_level SET DEFAULT 'private';
ALTER TABLE career.master_career_paths ALTER COLUMN visibility_level SET DEFAULT 'private';

COMMIT;
