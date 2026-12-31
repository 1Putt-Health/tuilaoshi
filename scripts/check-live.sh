#!/usr/bin/env bash
# Asks the server and the website the questions a player's phone would, and
# fails if either is down or misconfigured. Signs nobody in and writes no
# progress; the server only counts one failed pairing attempt.
#   scripts/check-live.sh [ADDRESS]     both are one app at one address
set -uo pipefail
app=${1:-https://www.tuilaoshi.app}
bad=0
body=$(mktemp)
trap 'rm -f "$body"' EXIT

# ask NAME WANTED-STATUS WANTED-TEXT curl-arguments...
ask() {
  local name=$1 want=$2 text=$3 got
  shift 3
  got=$(curl -sS --max-time 20 --retry 2 --retry-delay 3 -o "$body" -w '%{http_code}' "$@") || got="no answer"
  if [ "$got" = "$want" ] && grep -qF -- "$text" "$body"; then
    echo "ok: $name"
  else
    echo "::error::$name: wanted $want with \"$text\", got $got: $(head -c 200 "$body" | tr '\n' ' ')"
    bad=1
  fi
}

ask "the server answers" 401 "missing Bearer token" "$app/api/sync"
# Fails with a 500 while SESSION_SECRET is missing or too short.
ask "the server can check a sign-in" 401 "invalid or expired token" -H "Authorization: Bearer not-a-token" "$app/api/sync"
# Fails with a 500 while the database is missing, unreachable or not migrated.
ask "the server reaches its database" 404 "no such pairing code" -X POST -H "Content-Type: application/json" \
  -d '{"code":"000000","device":"live-check"}' "$app/api/pair/claim"
ask "the home page" 200 "Monkey King" "$app/"
ask "the privacy page" 200 "rivacy" "$app/privacy"
ask "the support page" 200 "support@tuilaoshi.app" "$app/support"
exit $bad
