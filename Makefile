# =============================================================================
# CAREER GRAPH PLATFORM: DATABASE MAKEFILE (PostgreSQL 18)
# =============================================================================

.PHONY: help docker-up docker-down docker-logs db-up db-down db-seed db-test db-reset test

# Load environment variables if .env exists
-include .env
export

help: ## Show this help message
	@echo "Available commands:"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-18s\033[0m %s\n", $$1, $$2}'

docker-up: ## Start PostgreSQL 18 and pgAdmin containers in background
	docker compose up -d

docker-down: ## Stop containers and remove volumes
	docker compose down -v

docker-logs: ## View container logs
	docker compose logs -f

pgadmin-up: ## Start pgAdmin container
	docker compose up -d pgadmin

db-up: ## Apply initial schema migration (UP)
	@chmod +x scripts/db.sh && ./scripts/db.sh up

db-down: ## Tear down database schema (DOWN)
	@chmod +x scripts/db.sh && ./scripts/db.sh down

db-seed: ## Seed master catalogs & demo profiles
	@chmod +x scripts/db.sh && ./scripts/db.sh seed

db-test: ## Run automated pure-SQL constraint & query test suites
	@chmod +x scripts/db.sh && ./scripts/db.sh test

test: db-test ## Alias for db-test

db-reset: ## Rebuild database from scratch & run tests (DOWN -> UP -> SEED -> TEST)
	@chmod +x scripts/db.sh && ./scripts/db.sh reset
