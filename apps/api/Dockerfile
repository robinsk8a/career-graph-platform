# syntax=docker/dockerfile:1
# Go API: static binary on a distroless base (no shell, runs as nonroot).
# Build context: apps/api

FROM golang:1.27.4-alpine AS build
WORKDIR /src
COPY go.mod go.sum ./
RUN go mod download
COPY . .
RUN CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /out/server ./cmd/server

# distroless publishes no version tags; :nonroot tracks Debian 13 security updates.
FROM gcr.io/distroless/static-debian13:nonroot
COPY --from=build /out/server /server
USER nonroot:nonroot
EXPOSE 8080
# No curl in distroless: the binary checks its own /healthz (which pings the database).
HEALTHCHECK --interval=10s --timeout=4s --start-period=5s --retries=3 CMD ["/server", "healthcheck"]
ENTRYPOINT ["/server"]
