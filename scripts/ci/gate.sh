#!/usr/bin/env bash
# The one answer a merge waits for. Reads GitHub's `needs` as JSON in NEEDS and
# fails unless every check the change needed ran and passed: a check that was
# cancelled, or skipped when it was needed, is not a pass.
set -euo pipefail
ok=true
result() { jq -r --arg j "$1" '.[$j].result // "missing"' <<< "$NEEDS"; }
wanted() { jq -r --arg j "$1" '.changes.outputs[$j] // "unknown"' <<< "$NEEDS"; }
if [ "$(result changes)" != success ]; then
  echo "::error::couldn't tell what changed (changes: $(result changes))"
  exit 1
fi
for j in go web ios; do
  w=$(wanted "$j") r=$(result "$j")
  if [ "$w" = false ] && [ "$r" = skipped ]; then
    echo "$j: not needed"
  elif [ "$r" = success ]; then
    echo "$j: passed"
  else
    echo "::error::$j: $r"
    ok=false
  fi
done
$ok
