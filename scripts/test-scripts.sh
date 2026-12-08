#!/usr/bin/env bash
# Tests for the release scripts. Usage: scripts/test-scripts.sh
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
failures=0
check() { # name expected actual
  if [ "$2" != "$3" ]; then
    echo "FAIL: $1: expected '$2', got '$3'" >&2
    failures=$((failures + 1))
  fi
}

today="$(date -u +%Y%m%d)"
check "release with run number" "0.1.15-preview.$today.12" "$("$ROOT/scripts/version.sh" v0.1.15 12)"
check "release, local build" "0.1.15-preview.$today.0" "$("$ROOT/scripts/version.sh" v0.1.15)"
check "nightly keeps its number" "0.1.16-preview.20261208.5905" \
  "$("$ROOT/scripts/version.sh" v0.1.16-nightly.20261208.5905 3)"

dir="$(mktemp -d)"
trap 'rm -rf "$dir"' EXIT
printf 'arm' >"$dir/F3-Code-mac-arm64.zip"
printf 'linux' >"$dir/F3-Code-linux-x86_64.AppImage"
"$ROOT/scripts/release-manifest.sh" 0.1.15-preview.20261208.12 v0.1.15 "$dir"
manifest="$dir/f3-release.json"
check "manifest version" "0.1.15-preview.20261208.12" "$(jq -r .version "$manifest")"
check "manifest upstream tag" "v0.1.15" "$(jq -r .upstreamTag "$manifest")"
check "manifest keys" "linux-x64 mac-arm64" "$(jq -r '.assets | keys | join(" ")' "$manifest")"
check "manifest asset name" "F3-Code-mac-arm64.zip" "$(jq -r '.assets["mac-arm64"].name' "$manifest")"
check "manifest sha256" "$(printf arm | shasum -a 256 | cut -d' ' -f1)" \
  "$(jq -r '.assets["mac-arm64"].sha256' "$manifest")"

cask="$dir/f3-code.rb"
"$ROOT/scripts/update-cask.sh" 0.1.15-preview.20261208.12 f3-0.1.15-12 aaa111 bbb222 >"$cask"
check "cask version" '  version "0.1.15-preview.20261208.12,f3-0.1.15-12"' "$(grep '^  version' "$cask")"
check "cask arm sha" 'arm:   "aaa111"' "$(grep -o 'arm:   "[a-z0-9]*"' "$cask")"
check "cask intel sha" 'intel: "bbb222"' "$(grep -A1 'sha256 arm' "$cask" | grep -o 'intel: "[a-z0-9]*"')"
check "cask url" 1 "$(grep -c 'releases/download/#{version.csv.second}/F3-Code-mac-#{arch}.zip' "$cask")"
check "cask removes quarantine" 1 "$(grep -c 'com.apple.quarantine' "$cask")"
check "cask lets the app update itself" 1 "$(grep -c '^  auto_updates true' "$cask")"
if command -v ruby >/dev/null; then
  check "cask is valid Ruby" "Syntax OK" "$(ruby -c "$cask" 2>&1)"
fi

[ "$failures" -eq 0 ] && echo ok || exit 1
