#!/usr/bin/env bash
set -euo pipefail

# Builds NeoNotch.app (and optionally NeoNotchSaver.saver via XcodeGen/xcodebuild).
# Run this on macOS 14+ (MacBook Neo, MacBook Air M1, or any Apple Silicon / Intel Mac).

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DIST_DIR="$ROOT_DIR/dist"
APP_BUNDLE="$DIST_DIR/NeoNotch.app"
CONTENTS_DIR="$APP_BUNDLE/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "Error: NeoNotch is a native macOS app and must be compiled on macOS." >&2
  exit 1
fi

echo "==> Building NeoNotch (release)..."
cd "$ROOT_DIR"
swift build -c release

BIN_PATH="$(swift build -c release --show-bin-path)/NeoNotch"
if [[ ! -f "$BIN_PATH" ]]; then
  echo "Error: Compiled binary not found at $BIN_PATH" >&2
  exit 1
fi

echo "==> Packaging $APP_BUNDLE..."
rm -rf "$APP_BUNDLE"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"
cp "$BIN_PATH" "$MACOS_DIR/NeoNotch"
chmod +x "$MACOS_DIR/NeoNotch"
cp "$ROOT_DIR/Config/Info.plist" "$CONTENTS_DIR/Info.plist"

if command -v codesign >/dev/null 2>&1; then
  echo "==> Ad-hoc code signing NeoNotch.app..."
  codesign --force --deep --sign - \
    --entitlements "$ROOT_DIR/Config/NeoNotch.entitlements" \
    "$APP_BUNDLE"
fi

echo "✓ Built $APP_BUNDLE"

if command -v xcodegen >/dev/null 2>&1 && command -v xcodebuild >/dev/null 2>&1; then
  echo "==> Building companion NeoNotchSaver.saver via XcodeGen..."
  xcodegen generate --spec "$ROOT_DIR/project.yml"
  xcodebuild -project "$ROOT_DIR/NeoNotch.xcodeproj" \
    -scheme NeoNotchSaver \
    -configuration Release \
    -derivedDataPath "$DIST_DIR/DerivedData" \
    CODE_SIGN_IDENTITY="-" \
    build
  SAVER_SRC="$DIST_DIR/DerivedData/Build/Products/Release/NeoNotchSaver.saver"
  if [[ -d "$SAVER_SRC" ]]; then
    rm -rf "$DIST_DIR/NeoNotchSaver.saver"
    cp -R "$SAVER_SRC" "$DIST_DIR/NeoNotchSaver.saver"
    echo "✓ Built $DIST_DIR/NeoNotchSaver.saver"
  fi
else
  echo "i Tip: Install XcodeGen (brew install xcodegen) + Xcode to also build NeoNotchSaver.saver for the macOS Screen Saver / Lock Screen."
fi

if [[ "${1:-}" == "--dmg" ]]; then
  "$ROOT_DIR/package_dmg.sh"
fi

echo ""
echo "To install:"
echo "  cp -R \"$APP_BUNDLE\" /Applications/"
echo "  open /Applications/NeoNotch.app"
if [[ -d "$DIST_DIR/NeoNotchSaver.saver" ]]; then
  echo "  open \"$DIST_DIR/NeoNotchSaver.saver\"   # installs Lock Screen saver"
fi
if [[ -f "$DIST_DIR/NeoNotch.dmg" ]]; then
  echo "  open \"$DIST_DIR/NeoNotch.dmg\""
fi
