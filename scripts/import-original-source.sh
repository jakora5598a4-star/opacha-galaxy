#!/usr/bin/env bash
set -euo pipefail

UPSTREAM_URL="https://github.com/yiotro/Opacha-mda.git"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

git clone --depth 1 "$UPSTREAM_URL" "$TMP_DIR/source"
mkdir -p core/src/main/java android/src/main/assets desktop/assets
cp -R "$TMP_DIR/source/src/." core/src/main/java/
cp -R "$TMP_DIR/source/assets/." android/src/main/assets/
cp -R "$TMP_DIR/source/assets/." desktop/assets/

echo "Imported original Opacha-mda Java source and assets."
