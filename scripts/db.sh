#!/usr/bin/env bash
set -euo pipefail

# =============================================================================
# DATABASE MIGRATION, SEED & TEST RUNNER (PostgreSQL 18)
# =============================================================================

DB_HOST="${POSTGRES_HOST:-localhost}"
DB_PORT="${POSTGRES_PORT:-5432}"
DB_USER="${POSTGRES_USER:-postgres}"
DB_NAME="${POSTGRES_DB:-career_db}"

export PGPASSWORD="${POSTGRES_PASSWORD:-postgres}"

echo "🐘 Running against PostgreSQL at ${DB_HOST}:${DB_PORT}/${DB_NAME}..."

run_sql() {
    local file="$1"
    echo "  -> Executing: ${file}"
    psql -h "${DB_HOST}" -p "${DB_PORT}" -U "${DB_USER}" -d "${DB_NAME}" -v ON_ERROR_STOP=1 -f "${file}"
}

case "${1:-up}" in
    up)
        echo "🚀 Applying migrations (UP)..."
        run_sql "database/migrations/000001_init_schema.up.sql"
        echo "✅ Migrations applied successfully."
        ;;
    down)
        echo "⚠️ Reverting schema (DOWN)..."
        run_sql "database/migrations/000001_init_schema.down.sql"
        echo "✅ Teardown complete."
        ;;
    seed)
        echo "🌱 Seeding master catalogs & test profiles..."
        run_sql "database/seeds/000001_catalog_seeds.sql"
        run_sql "database/seeds/000002_demo_profile.sql"
        echo "✅ Seeds applied successfully."
        ;;
    test)
        echo "🧪 Running Pure-SQL Automated Test Suites..."
        run_sql "database/tests/test_constraints.sql"
        run_sql "database/tests/test_queries.sql"
        echo "🎉 All database tests passed successfully!"
        ;;
    reset)
        echo "🔄 Resetting database (DOWN -> UP -> SEED -> TEST)..."
        run_sql "database/migrations/000001_init_schema.down.sql"
        run_sql "database/migrations/000001_init_schema.up.sql"
        run_sql "database/seeds/000001_catalog_seeds.sql"
        run_sql "database/seeds/000002_demo_profile.sql"
        run_sql "database/tests/test_constraints.sql"
        run_sql "database/tests/test_queries.sql"
        echo "✅ Full database reset & test verification complete."
        ;;
    *)
        echo "Usage: $0 {up|down|seed|test|reset}"
        exit 1
        ;;
esac
