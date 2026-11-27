# =============================================================================
# CAREER GRAPH PLATFORM: DATABASE MAKEFILE (PostgreSQL 18)
# =============================================================================

.PHONY: help docker-up docker-down docker-logs pgadmin-up db-up db-down db-version db-force db-new db-seed db-test db-schema-dump db-reset test api-run api-test web-install web-dev web-test web-check web-build stack-up stack-down stack-logs smoke

# Load environment variables if .env exists
-include .env
export

DB := ./scripts/db.sh

help: ## Show this help message
	@echo "Available commands:"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-18s\033[0m %s\n", $$1, $$2}'

docker-up: ## Start PostgreSQL 18 and pgAdmin containers in background
	docker compose up -d

docker-down: ## Stop containers and remove volumes (deletes local data)
	docker compose down -v

docker-logs: ## View container logs
	docker compose logs -f

pgadmin-up: ## Start pgAdmin container
	docker compose up -d pgadmin

db-up: ## Apply all pending migrations (golang-migrate)
	@$(DB) up

db-down: ## Revert ALL migrations (drops the career schema)
	@$(DB) down

db-version: ## Show the current migration version
	@$(DB) version

db-force: ## Mark a dirty migration version as clean: make db-force v=1
	@$(DB) force $(v)

db-new: ## Create a new numbered migration pair: make db-new name=add_outcomes
	@$(DB) new $(name)

db-seed: ## Seed master catalogs & demo profiles
	@$(DB) seed

db-test: ## Run automated pure-SQL constraint & query test suites
	@$(DB) test

test: db-test ## Alias for db-test

db-schema-dump: ## Regenerate database/schema.sql from the live database
	@$(DB) schema-dump

db-reset: ## Rebuild database from scratch & run tests (DOWN -> UP -> SEED -> TEST)
	@$(DB) reset

api-run: ## Run the Go API locally (needs the database up; reads DATABASE_URL from .env)
	cd apps/api && go run ./cmd/server

api-test: ## Run Go unit + integration tests (integration tests need DATABASE_URL)
	cd apps/api && go test ./...

web-install: ## Install web dependencies (apps/web)
	cd apps/web && npm ci

web-dev: ## Run the SvelteKit dev server on :5173 (proxies /v1 to the API; run api-run too)
	cd apps/web && npm run dev

web-test: ## Run web unit and component tests (Vitest)
	cd apps/web && npm test

web-check: ## Type-check the web app (svelte-check)
	cd apps/web && npm run check

web-build: ## Build the web app for production (adapter-node, output in apps/web/build)
	cd apps/web && npm run build

stack-up: ## Build and start the full stack (Postgres, API, web, Caddy on :8000); then db-up/db-seed if new
	docker compose --profile app up -d --build

stack-down: ## Stop the full stack (keeps data volumes)
	docker compose --profile app down

stack-logs: ## Follow API, web and Caddy logs
	docker compose --profile app logs -f api web caddy

smoke: ## Smoke-test the running stack through Caddy: make smoke [url=http://localhost:8000]
	@./scripts/smoke.sh $(url)
