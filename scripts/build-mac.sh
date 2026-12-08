#!/usr/bin/env bash
# Builds F3 Code.app for this Mac: applies the patches, installs, builds and checks it.
# Usage: scripts/build-mac.sh [tag]   (default: the newest T3 Code release; F3_CHANNEL=nightly for nightlies)
# The app lands in work/out; scripts/install-mac.sh copies it to /Applications.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$ROOT/work/t3code"
OUT="$ROOT/work/out"
export PATH="$HOME/.cargo/bin:$PATH"

"$ROOT/scripts/apply.sh" "${1:-}"
TAG="$(cat "$ROOT/work/base-tag")"

VERSION="$("$ROOT/scripts/version.sh" "$TAG")"
echo "F3 Code version: $VERSION"

cd "$WORK"
vp install
# Recorded in the app for its check for newer T3 Code versions.
export F3_UPSTREAM_TAG="$TAG"
# Recorded in the app so its update check compares commits; -dirty when the patches, scripts or
# branding have changes that are not committed, which no release can be newer than.
F3_COMMIT="$(git -C "$ROOT" rev-parse HEAD)"
if [ -n "$(git -C "$ROOT" status --porcelain -- patches scripts branding)" ]; then
  F3_COMMIT="$F3_COMMIT-dirty"
fi
export F3_COMMIT
echo "F3 Code commit: $F3_COMMIT"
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
