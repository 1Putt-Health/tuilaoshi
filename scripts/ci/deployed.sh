#!/usr/bin/env bash
# Waits for Vercel's deployments of a commit, and fails if one failed.
#   scripts/ci/deployed.sh OWNER/REPO SHA
# A failed deployment can leave an older "pending" behind under another name
# (seen on 2026-12-29), so each deployment's newest word, by its address, counts.
set -euo pipefail
repo=$1 sha=$2
for i in $(seq 1 40); do
  all=$(gh api "repos/$repo/commits/$sha/statuses?per_page=100" --jq '
    [.[] | select(.context | startswith("Vercel"))] | group_by(.target_url | split("/") | last)
    | map(max_by(.created_at)) | map({context, state, target_url})')
  echo "$i: $(jq -c 'map("\(.context): \(.state)")' <<< "$all")"
  if jq -e 'any(.state == "failure" or .state == "error")' <<< "$all" > /dev/null; then
    jq -r '.[] | select(.state == "failure" or .state == "error") | "::error::\(.context) did not deploy: \(.target_url)"' <<< "$all"
    exit 1
  fi
  # Vercel takes a moment to say it has begun; three minutes without a word
  # means nothing deploys.
  if jq -e 'length > 0 and all(.state == "success")' <<< "$all" > /dev/null && [ "$i" -gt 2 ]; then exit 0; fi
  if [ "$i" -ge 12 ] && [ "$all" = "[]" ]; then echo "Vercel deployed nothing for this commit"; exit 0; fi
  sleep 15
done
echo "::error::still deploying after 10 minutes"
exit 1
