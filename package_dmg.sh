#!/usr/bin/env bash
set -euo pipefail

# Packages dist/NeoNotch.app (and dist/NeoNotchSaver.saver if present) into a drag-and-drop dist/NeoNotch.dmg.
# Must be run on macOS (uses Apple's hdiutil).

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DIST_DIR="$ROOT_DIR/dist"
APP_BUNDLE="$DIST_DIR/NeoNotch.app"
SAVER_BUNDLE="$DIST_DIR/NeoNotchSaver.saver"
STAGE_DIR="$DIST_DIR/dmg-staging"
DMG_PATH="$DIST_DIR/NeoNotch.dmg"

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "Error: hdiutil is only available on macOS. Run this script on your Mac or via GitHub Actions (macos-15)." >&2
  exit 1
fi

if [[ ! -d "$APP_BUNDLE" ]]; then
  echo "==> $APP_BUNDLE not found; running build.sh first..."
  "$ROOT_DIR/build.sh"
fi

echo "==> Preparing DMG staging directory..."
rm -rf "$STAGE_DIR" "$DMG_PATH"
mkdir -p "$STAGE_DIR"

cp -R "$APP_BUNDLE" "$STAGE_DIR/NeoNotch.app"
ln -s /Applications "$STAGE_DIR/Applications"

if [[ -d "$SAVER_BUNDLE" ]]; then
  cp -R "$SAVER_BUNDLE" "$STAGE_DIR/NeoNotchSaver.saver"
fi

cat > "$STAGE_DIR/INSTALL.txt" <<'TXT'
NeoNotch Installation
---------------------
1. Drag NeoNotch.app into Applications.
2. Open NeoNotch from Applications (on first run, if macOS warns about an
   unsigned developer, right-click NeoNotch.app -> Open, or run:
   xattr -dr com.apple.quarantine /Applications/NeoNotch.app).
3. Optional Lock Screen Saver:
   Double-click NeoNotchSaver.saver (if included) to install it into
   System Settings -> Screen Saver.

Shortcuts:
  Control + Option + N  -> Expand / Collapse Notch
  Control + Option + L  -> StandBy Lock Mode
  Esc                   -> Exit StandBy
  Control + Command + Q -> System Lock Mac
TXT

echo "==> Creating compressed DMG at $DMG_PATH..."
hdiutil create \
  -volname "NeoNotch" \
  -srcfolder "$STAGE_DIR" \
  -ov \
  -format UDZO \
  "$DMG_PATH"

rm -rf "$STAGE_DIR"
echo "✓ Created $DMG_PATH"
