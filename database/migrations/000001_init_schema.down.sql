-- =============================================================================
-- MIGRATION 000001: INITIAL CAREER SCHEMA (DOWN)
-- Schema: career
-- Database Engine: PostgreSQL 18
-- Description: Complete clean teardown of career schema, tables, triggers,
--              domains, and functions.
-- =============================================================================

BEGIN;

DROP SCHEMA IF EXISTS career CASCADE;

COMMIT;
