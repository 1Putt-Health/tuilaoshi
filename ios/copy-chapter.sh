#!/bin/zsh
# Copies the 3D game into the app bundle, when scripts/ios-game.py has put
# it in ios/chapter.
set -eu
DEST="${TARGET_BUILD_DIR}/${UNLOCALIZED_RESOURCES_FOLDER_PATH}/chapter"
rm -rf "$DEST"
[ -f "${SRCROOT}/chapter/index.html" ] || { echo "No 3D game to copy; the app opens at camp."; exit 0; }
mkdir -p "$DEST"
/usr/bin/rsync -a --exclude '.DS_Store' "${SRCROOT}/chapter/" "$DEST/"
