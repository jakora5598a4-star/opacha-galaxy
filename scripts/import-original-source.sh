#!/usr/bin/env bash
set -euo pipefail

# Import the pinned upstream LibGDX game source without altering gameplay code
# or any original image/audio/font assets. The reference APK is used for
# validation; generated or recolored replacement sprites are intentionally
# not produced here.

UPSTREAM_URL="https://github.com/yiotro/Opacha-mda.git"
UPSTREAM_COMMIT="7e95e1f81281f693a190dcf663a6822106cf59ce"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

git init "$TMP_DIR/source"
git -C "$TMP_DIR/source" remote add origin "$UPSTREAM_URL"
git -C "$TMP_DIR/source" fetch --depth 1 origin "$UPSTREAM_COMMIT"
git -C "$TMP_DIR/source" checkout --detach FETCH_HEAD

mkdir -p core/src/main/java android/src/main/assets desktop/assets
cp -R "$TMP_DIR/source/src/." core/src/main/java/
cp -R "$TMP_DIR/source/assets/." android/src/main/assets/
cp -R "$TMP_DIR/source/assets/." desktop/assets/

# Fail early if the expected original game assets are missing.
for asset in \
  game/atlas/atlas_texture.png \
  game/atlas/atlas_structure.txt \
  game/atlas/planet_red.png \
  game/atlas/planet_green.png \
  game/atlas/planet_cyan.png \
  game/atlas/planet_yellow.png
do
  test -s "android/src/main/assets/$asset" || {
    echo "Missing required upstream asset: $asset" >&2
    exit 1
  }
done

echo "Imported pinned upstream source and original assets unchanged."
