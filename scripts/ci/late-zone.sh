#!/usr/bin/env bash
# Prints the time zone where it is now between 23:00 and midnight, so a test
# that breaks late in the day breaks on every run, not one hour in 24.
set -euo pipefail
hour=$((10#$(date -u +%H)))
ahead=$((23 - hour))
[ "$ahead" -le 14 ] || ahead=$((ahead - 24))
# Etc's signs are the other way round: Etc/GMT-5 is five hours ahead of UTC.
if [ "$ahead" -ge 0 ]; then echo "Etc/GMT-$ahead"; else echo "Etc/GMT+$((-ahead))"; fi
