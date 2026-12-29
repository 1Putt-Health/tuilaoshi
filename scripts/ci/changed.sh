#!/usr/bin/env bash
# Reads changed file names on stdin and prints which checks they need, as
# go=, web= and ios= lines for GITHUB_OUTPUT. No names at all means the list
# couldn't be read, and then everything runs.
set -euo pipefail
go=false web=false ios=false any=false
while IFS= read -r f; do
  [ -n "$f" ] || continue
  any=true
  case "$f" in
    wiki/* | docs/features.md | docs/battle-states.md) go=true ;; # the Go tests read these
    *.md | docs/*) ;;
    *) go=true ;;
  esac
  case "$f" in
    apps/* | package.json | package-lock.json | turbo.json | .npmrc | ios/AppStore/privacy-policy.md) web=true ;;
    .github/workflows/web.yml | scripts/check-live.sh) web=true ;;
  esac
  case "$f" in
    ios/AppStore/*) ;; # store texts and pictures aren't in the build
    ios/* | mobile/* | internal/* | go.mod | go.sum | .github/workflows/ios.yml) ios=true ;;
  esac
  # The workflow that runs the others, and this script, need all of them.
  case "$f" in .github/workflows/ci.yml | scripts/ci/changed.sh) go=true web=true ios=true ;; esac
done
$any || go=true web=true ios=true
echo "go=$go"
echo "web=$web"
echo "ios=$ios"
