#!/bin/sh
set -eu

APP="$HOME/Applications/Play Roblox.app"
SUPP="$HOME/Library/Application Support/BackgroundPad"

osascript -e 'tell application "System Events" to delete login item "Play Roblox"' >/dev/null 2>&1 || true
rm -rf "$APP" "$SUPP"

if [ -d /Applications/Roblox.app ]; then
  osascript -e 'tell application "System Events" to make login item at end with properties {path:"/Applications/Roblox.app", hidden:false}' >/dev/null 2>&1 || true
fi

echo "Removed. Quit Roblox to unload the library."
