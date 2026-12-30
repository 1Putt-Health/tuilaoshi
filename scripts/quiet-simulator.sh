#!/usr/bin/env bash
# Keeps a new simulator's own background work off the machine.
#
#   scripts/quiet-simulator.sh UDID     before its first boot
#
# A simulator starting for the first time sets up its widgets, wallpaper,
# health, photo analysis, Siri and Apple Intelligence, for ten minutes and
# more. On CI's three processors and 7 GB that made one look at the screen
# take seconds, ran the machine out of memory and lost taps (#1006). None of
# it is ours, so those services are switched off, for this simulator only.
#
# launchd reads the list from the simulator's directory under
# /private/var/tmp as it starts (how SimSlim does it,
# github.com/mobai-app/simslim). An Xcode that stops reading it leaves the
# simulator as Apple ships it: slow, but the tests still run.
set -euo pipefail
udid="${1:?usage: quiet-simulator.sh UDID}"
dir="/private/var/tmp/com.apple.CoreSimulator.SimDevice.$udid"

services=(
  # Widgets and wallpaper
  PosterBoard chronod liveactivitiesd navd linkd
  # Siri and Apple Intelligence
  assistant_cdmd assistant_service siriactionsd siriinferenced siriknowledged sirittsd siri.context.service
  intelligenceplatformd intelligencecontextd intelligenceflowd intelligencetasksd generativeexperiencesd
  knowledgeconstructiond textunderstandingd modelcatalogd modelmanagerd mlhostd mlruntimed suggestd parsecd parsec-fbf
  proactiveeventtrackerd
  # Health and Home
  healthd healthappd healthcontentd healtheventsd healthrecordsd finhealthd homed homeeventsd
  fitcore fitcore.session fitnesscoachingd fitnessintelligenced activityawardsd activitysharingd
  # Photos
  photoanalysisd mediaanalysisd mediaanalysisd.service mediastream.mstreamd
  # Push, the App Store's offers, and reports to Apple
  apsd amsengagementd ap.adprivacyd ap.promotedcontentd rtcreportingd geoanalyticsd triald
  # News, weather and tips
  newsd weatherd tipsd
)

mkdir -p "$dir"
{
  echo '<?xml version="1.0" encoding="UTF-8"?>'
  echo '<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">'
  echo '<plist version="1.0"><dict>'
  printf '<key>com.apple.%s</key><true/>\n' "${services[@]}"
  echo '</dict></plist>'
} > "$dir/disabled.plist"
echo "quiet-simulator: ${#services[@]} background services off for $udid"
