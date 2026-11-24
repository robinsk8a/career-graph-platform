# Career Graph API (Go)

First vertical slice of the backend: a health check and the profile summary card.

| Method | Path | What it returns |
| --- | --- | --- |
| `GET` | `/healthz` | `200 {"status":"ok"}` when the database answers, `503` otherwise |
| `GET` | `/v1/profiles/{username}` | The profile summary card (primary career path and its pillars) |

## Who sees what

The server decides the audience from the request; a caller can never choose it.

| Request | Audience | Sees |
| --- | --- | --- |
| No token | `public` | Public items only |
| `X-Share-Token: <token>` matching the user's share link | `shared` | Public + unlisted items |
| Any other token | `public` | Public items only |
| Authenticated owner | `owner` | Everything (not built yet: needs authentication) |

The token travels in a header, not the URL, so it never lands in access logs, proxy logs or browser history. The server logs the path only. The `share_token` field is only returned to the owner. A profile that does not exist and a profile the audience cannot see both return the same `404`.

## Run it

From the repository root, with the database up and migrated (`make docker-up db-up db-seed`):

```bash
cd apps/api
go mod tidy          # first time only: downloads modules and writes go.sum
cd ../..
make api-run         # http://localhost:8080/healthz
make api-test        # unit + integration tests
```

Configuration comes from the environment (the root `Makefile` loads `.env`):

| Variable | Default | Notes |
| --- | --- | --- |
| `DATABASE_URL` | none (required) | PostgreSQL connection string |
| `API_PORT` | `8080` | HTTP port |

## Layout

```text
apps/api/
├── cmd/server/main.go        # Entrypoint: config, pool, router, graceful shutdown
└── internal/
    ├── config/               # Environment variables
    ├── model/                # Domain types (Audience, ProfileSummary)
    ├── repository/           # SQL queries (pgx) + integration tests
    ├── service/              # Business rules: audience resolution, validation
    └── handler/              # HTTP routes, JSON, logging
```

## Tests

- **Unit tests** (`handler`, `service`) run anywhere, with fakes instead of a database.
- **Integration tests** (`repository`) run the real queries and are skipped when `DATABASE_URL` is not set. Each test creates its own user and deletes it afterwards, so they never depend on or change the demo seeds.

## Queries

Queries are hand-written with pgx for now and mirror `database/queries`. The integration tests check the same privacy rules as `database/tests/test_query_fixes.sql`, so drift between the two shows up as a failing test. sqlc can replace the hand-written layer once there are more queries.
