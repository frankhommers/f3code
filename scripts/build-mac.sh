#!/usr/bin/env bash
# Builds F3 Code.app for this Mac: applies the patches, installs, builds and checks it.
# Usage: scripts/build-mac.sh [tag]   (default: the newest T3 Code nightly)
# The app lands in work/out; scripts/install-mac.sh copies it to /Applications.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$ROOT/work/t3code"
OUT="$ROOT/work/out"
export PATH="$HOME/.cargo/bin:$PATH"

"$ROOT/scripts/apply.sh" "${1:-}"
TAG="$(cat "$ROOT/work/base-tag")"

# v0.1.14-nightly.20261205.5748 -> 0.1.14-preview.20261205.5748. A preview version builds
# without an update feed, so F3 Code never updates itself to plain T3 Code.
VERSION="$(echo "${TAG#v}" | sed -E 's/-nightly\./-preview./')"
case "$VERSION" in
  *-preview.*) ;;
  *) VERSION="${VERSION}-preview.$(date +%Y%m%d).1" ;;
esac
echo "F3 Code version: $VERSION"

cd "$WORK"
vp install
rm -rf "$OUT"
node scripts/build-desktop-artifact.ts --platform mac --target dir --arch "$(uname -m)" \
  --build-version "$VERSION" --output-dir "$OUT"

APP="$(find "$OUT" -maxdepth 3 -name 'F3 Code.app' -type d | head -1)"
if [ -z "$APP" ]; then
  echo "FAILED: no F3 Code.app in $OUT" >&2
  exit 1
fi

"$ROOT/scripts/check-no-telemetry.sh" "$APP"

codesign --force --deep --sign - "$APP"
codesign --verify --deep --strict "$APP"
echo "Built: $APP"
