#!/usr/bin/env bash
# Copies the built F3 Code.app from work/out to /Applications (quit F3 Code first).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$(find "$ROOT/work/out" -maxdepth 3 -name 'F3 Code.app' -type d | head -1)"
[ -n "$APP" ] || { echo "No F3 Code.app in work/out; run scripts/build-mac.sh first." >&2; exit 1; }
if LC_ALL=C pgrep -f "/Applications/F3 Code.app/Contents/MacOS/" >/dev/null; then
  echo "F3 Code is running; quit it first." >&2
  exit 1
fi
rm -rf "/Applications/F3 Code.app"
ditto "$APP" "/Applications/F3 Code.app"
codesign --verify --deep --strict "/Applications/F3 Code.app"
echo "Installed /Applications/F3 Code.app ($(defaults read "/Applications/F3 Code.app/Contents/Info.plist" CFBundleShortVersionString))"
