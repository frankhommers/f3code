#!/usr/bin/env bash
# Writes <dir>/f3-release.json for the release assets in <dir>. The app reads it to find the
# download for its platform and to check the download. With the F3 Code commit, the app compares
# commits instead of versions for a release of the T3 Code version it was built from.
# Usage: scripts/release-manifest.sh <version> <T3 Code tag> <dir> [F3 Code commit]
set -euo pipefail
VERSION="${1:?usage: release-manifest.sh <version> <tag> <dir>}"
TAG="${2:?usage: release-manifest.sh <version> <tag> <dir>}"
DIR="${3:?usage: release-manifest.sh <version> <tag> <dir>}"
COMMIT="${4:-}"

assets='{}'
for entry in mac-arm64:F3-Code-mac-arm64.zip mac-x64:F3-Code-mac-x64.zip \
  win-x64:F3-Code-win-x64-setup.exe linux-x64:F3-Code-linux-x86_64.AppImage; do
  key="${entry%%:*}"
  name="${entry#*:}"
  [ -f "$DIR/$name" ] || continue
  sha="$(shasum -a 256 "$DIR/$name" | cut -d' ' -f1)"
  assets="$(jq -c --arg key "$key" --arg name "$name" --arg sha "$sha" \
    '. + {($key): {name: $name, sha256: $sha}}' <<<"$assets")"
done
jq -n --arg version "$VERSION" --arg tag "$TAG" --arg commit "$COMMIT" --argjson assets "$assets" \
  '{version: $version, upstreamTag: $tag} + (if $commit == "" then {} else {f3Commit: $commit} end)
    + {assets: $assets}' >"$DIR/f3-release.json"
