#!/bin/sh
set -eu

ROOT=$(cd "$(dirname "$0")" && pwd)
SUPP="$HOME/Library/Application Support/BackgroundPad"
APP="$HOME/Applications/Play Roblox.app"
LOGIN=1

if [ "${1:-}" = "--no-login-item" ]; then
  LOGIN=0
fi

if [ ! -d /Applications/Roblox.app ]; then
  echo "Roblox.app not found in /Applications." >&2
  exit 1
fi

if ! xcode-select -p >/dev/null 2>&1; then
  echo "Xcode Command Line Tools are required (xcode-select --install)." >&2
  exit 1
fi

mkdir -p "$SUPP" "$APP/Contents/MacOS"

clang -dynamiclib -O2 -arch "$(uname -m)" -framework Cocoa -framework GameController \
  -o "$SUPP/BackgroundPad.dylib" "$ROOT/src/BackgroundPad.m"
codesign -s - -f "$SUPP/BackgroundPad.dylib" 2>/dev/null
cp "$ROOT/src/entitlements.plist" "$SUPP/entitlements.plist"

cp "$ROOT/src/Info.plist" "$APP/Contents/Info.plist"
cp "$ROOT/src/launcher" "$APP/Contents/MacOS/launcher"
chmod +x "$APP/Contents/MacOS/launcher"
codesign -s - -f "$APP" 2>/dev/null

if [ "$LOGIN" = 1 ]; then
  osascript -e 'tell application "System Events" to delete login item "Roblox"' >/dev/null 2>&1 || true
  osascript -e "tell application \"System Events\" to make login item at end with properties {path:\"$APP\", hidden:false}" >/dev/null 2>&1 || true
fi

echo "Installed: $APP"
echo "Start Roblox from that app, not from the Roblox icon."
echo "If macOS asks, allow it under System Settings > Privacy & Security > App Management."
