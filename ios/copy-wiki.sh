#!/bin/zsh
# Copies the repo's wiki into the app bundle at build time: content only.
# The bundle is the App Store's binary, so nothing from wiki/private goes
# in: the courses come from the game's server to accounts allowed them,
# after signing in (Settings, Download the course). Nor do the learner's
# progress, backups, saves or crash log, or the wiki's own log and index.
set -eu
SRC="${SRCROOT}/../wiki/"
DEST="${TARGET_BUILD_DIR}/${UNLOCALIZED_RESOURCES_FOLDER_PATH}/wiki/"
mkdir -p "$DEST"
/usr/bin/rsync -a --delete --delete-excluded \
  --exclude '.DS_Store' --exclude 'progress.db*' --exclude 'backups/' \
  --exclude '*.imported' --exclude '*.adopted' --exclude 'saves/' --exclude 'sessions/' \
  --exclude 'crash.log' --exclude 'images/' \
  --exclude '/private/' --exclude '/log.md' --exclude '/index.md' \
  --exclude '/journey.yaml' --exclude '/study.yaml' --exclude '/word-schedule.yaml' \
  --exclude '/settings.yaml' --exclude '/forge.yaml' \
  "$SRC" "$DEST"
# The level check saves into the overview, so that page goes in, without its
# section about the wiki's first learner.
if [[ -f "$SRC/overview.md" ]]; then
  /usr/bin/awk '/^## /{skip = ($0 == "## Learner Profile")} !skip' "$SRC/overview.md" > "$DEST/overview.md"
fi
