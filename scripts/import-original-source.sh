#!/usr/bin/env bash
set -euo pipefail

UPSTREAM_URL="https://github.com/yiotro/Opacha-mda.git"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

git clone --depth 1 "$UPSTREAM_URL" "$TMP_DIR/source"
git -C "$TMP_DIR/source" checkout 7e95e1f81281f693a190dcf663a6822106cf59ce
mkdir -p core/src/main/java android/src/main/assets desktop/assets
cp -R "$TMP_DIR/source/src/." core/src/main/java/
cp -R "$TMP_DIR/source/assets/." android/src/main/assets/
cp -R "$TMP_DIR/source/assets/." desktop/assets/

# Restore the original high-resolution game textures on the first launch.
# Keep later user-selected graphics settings unchanged.
python3 - <<'PY'
from pathlib import Path

settings = Path("core/src/main/java/yio/tro/opacha/SettingsManager.java")
source = settings.read_text()
needle = '        thinBezels = prefs.getBoolean("thin_bezels", false);\n'
patch = needle + '''
        if (!prefs.getBoolean("original_graphics_restored", false)) {
            graphicsQuality = 2;
            colorblindMode = false;
            prefs.putInteger("graphics_quality", graphicsQuality);
            prefs.putBoolean("colorblind", false);
            prefs.putBoolean("original_graphics_restored", true);
            prefs.flush();
        }
'''
if source.count(needle) != 1:
    raise SystemExit("Could not safely locate original graphics settings initialization")
settings.write_text(source.replace(needle, patch))
PY

echo "Imported original Opacha-mda Java source and assets."
