#!/usr/bin/env bash
set -euo pipefail

# =============================================================================
# DATABASE MIGRATION, SEED & TEST RUNNER (PostgreSQL 18)
# Everything runs through Docker: no local psql or migrate install needed.
#   - Migrations: golang-migrate (compose service "migrate", tracks schema_migrations)
#   - Seeds/tests: psql inside the postgres container
# =============================================================================

cd "$(dirname "$0")/.."

DB_USER="${POSTGRES_USER:-postgres}"
DB_NAME="${POSTGRES_DB:-career_db}"
MIGRATIONS_DIR="database/migrations"

migrate() {
    docker compose run --rm migrate "$@"
}

run_sql() {
    local file="$1"
    echo "  -> Executing: ${file}"
    docker compose exec -T postgres \
        psql -U "${DB_USER}" -d "${DB_NAME}" -v ON_ERROR_STOP=1 -q < "${file}"
}

seed() {
    echo "🌱 Seeding master catalogs & demo profiles..."
    run_sql "database/seeds/000001_catalog_seeds.sql"
    run_sql "database/seeds/000002_demo_profile.sql"
    echo "✅ Seeds applied successfully."
}

run_tests() {
    echo "🧪 Running Pure-SQL Automated Test Suites..."
    run_sql "database/tests/test_constraints.sql"
    run_sql "database/tests/test_queries.sql"
    run_sql "database/tests/test_query_fixes.sql"
    run_sql "database/tests/test_integrity.sql"
    echo "🎉 All database tests passed successfully!"
}

case "${1:-up}" in
    up)
        echo "🚀 Applying pending migrations (UP)..."
        migrate up
        echo "✅ Migrations applied."
        ;;
    down)
        echo "⚠️ Reverting ALL migrations (DOWN)..."
        migrate down -all
        echo "✅ Teardown complete."
        ;;
    version)
        migrate version
        ;;
    force)
        # Recover from a failed (dirty) migration: mark version N as clean.
        [[ -n "${2:-}" ]] || { echo "Usage: $0 force <version>"; exit 1; }
        migrate force "$2"
        ;;
    new)
        [[ -n "${2:-}" ]] || { echo "Usage: $0 new <snake_case_name>"; exit 1; }
        migrate create -ext sql -dir /migrations -seq -digits 6 "$2"
        ls -1 "${MIGRATIONS_DIR}" | tail -2
        ;;
    seed)
        seed
        ;;
    test)
        run_tests
        ;;
    schema-dump)
        echo "📸 Regenerating database/schema.sql from the live database..."
        docker compose exec -T postgres \
            pg_dump -U "${DB_USER}" -d "${DB_NAME}" \
                --schema-only --schema=career --no-owner --no-privileges \
                --restrict-key=careergraph \
            > database/schema.sql
        echo "✅ database/schema.sql updated (generated file: do not edit by hand)."
        ;;
    reset)
        echo "🔄 Resetting database (DOWN -> UP -> SEED -> TEST)..."
        migrate down -all
        migrate up
        seed
        run_tests
        echo "✅ Full database reset & test verification complete."
        ;;
    *)
        echo "Usage: $0 {up|down|version|force <v>|new <name>|seed|test|schema-dump|reset}"
        exit 1
        ;;
esac
