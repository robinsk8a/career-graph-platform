-- =============================================================================
-- MIGRATION 000002: PRIVATE BY DEFAULT (DOWN)
-- Restores the previous 'public' default. Existing rows are not changed.
-- =============================================================================

BEGIN;

ALTER TABLE career.projects            ALTER COLUMN visibility_level SET DEFAULT 'public';
ALTER TABLE career.publications        ALTER COLUMN visibility_level SET DEFAULT 'public';
ALTER TABLE career.professional_pillars ALTER COLUMN visibility_level SET DEFAULT 'public';
ALTER TABLE career.master_career_paths ALTER COLUMN visibility_level SET DEFAULT 'public';

COMMIT;
