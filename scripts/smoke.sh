#!/usr/bin/env bash
set -uo pipefail

# =============================================================================
# SMOKE TEST: the running stack, through the reverse proxy, from outside.
# Usage: scripts/smoke.sh [base_url] [username] [share_token]
#   defaults: http://localhost:8000, the demo profile alex_morgan and the demo
#   token of Alex's second path (database/seeds/000002_demo_profile.sql).
# Run it after `make stack-up` locally, and against the VPS after a deploy
# (pass a real username/token there; the token goes in a header only).
# =============================================================================

BASE="${1:-http://localhost:8000}"
USERNAME="${2:-alex_morgan}"
TOKEN="${3:-22222222-2222-2222-2222-222222222222}"

passed=0
failed=0
TMP="$(mktemp -d)"
trap 'rm -rf "${TMP}"' EXIT

check() { # name, condition result (0 = pass), detail
    if [[ "$2" == 0 ]]; then
        passed=$((passed + 1)); echo "  [PASS] $1"
    else
        failed=$((failed + 1)); echo "  [FAIL] $1 ($3)"
    fi
}

# request <name> <path> [header]: saves status, headers and body under TMP/<name>
request() {
    local name="$1" path="$2" header="${3:-}"
    local args=(-s -o "${TMP}/${name}.body" -D "${TMP}/${name}.headers" -w '%{http_code}' --max-time 10)
    [[ -n "${header}" ]] && args+=(-H "${header}")
    curl "${args[@]}" "${BASE}${path}" > "${TMP}/${name}.status" 2>/dev/null || echo "000" > "${TMP}/${name}.status"
}
status() { cat "${TMP}/$1.status"; }
header() { grep -i "^$2:" "${TMP}/$1.headers" 2>/dev/null | head -1 | cut -d: -f2- | tr -d ' \r'; }

echo "🔥 Smoke test against ${BASE}"

# 1. The profile page is rendered on the server (the name is in the HTML).
request page "/p/${USERNAME}"
grep -q "${USERNAME}" "${TMP}/page.body" 2>/dev/null; in_html=$?
[[ "$(status page)" == 200 && ${in_html} == 0 ]]; check "GET /p/${USERNAME} renders the card on the server" $? "status $(status page)"

# 2. An unknown profile is a real 404.
request missing "/p/no_such_user_zz"
[[ "$(status missing)" == 404 ]]; check "GET /p/no_such_user_zz answers 404" $? "status $(status missing)"

# 3. /v1 reaches the API: public audience, never cached.
request public "/v1/profiles/${USERNAME}"
[[ "$(status public)" == 200 && "$(header public x-audience)" == public ]]; check "GET /v1/profiles/${USERNAME} is public without a token" $? "status $(status public), audience '$(header public x-audience)'"
[[ "$(header public cache-control)" == "private,no-store" ]]; check "API responses are not cacheable" $? "cache-control '$(header public cache-control)'"

# 4. The share token travels in the header and opens the shared view.
request shared "/v1/profiles/${USERNAME}" "X-Share-Token: ${TOKEN}"
[[ "$(status shared)" == 200 && "$(header shared x-audience)" == shared ]]; check "X-Share-Token header opens the shared view" $? "status $(status shared), audience '$(header shared x-audience)'"

# 5. Internal endpoints are not reachable from outside.
request health "/healthz"
grep -q '"status"' "${TMP}/health.body" 2>/dev/null; is_api_health=$?
[[ "$(status health)" != 000 && ${is_api_health} != 0 ]]; check "/healthz is not exposed" $? "status $(status health)"

echo "🏁 ${passed} passed, ${failed} failed"
[[ ${failed} == 0 ]]
