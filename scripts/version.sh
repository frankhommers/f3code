#!/usr/bin/env bash
# Prints the F3 Code build version for a T3 Code tag. It is always a preview version, so T3
# Code's own update feed never applies; F3 Code updates from its own releases instead.
#   v0.1.15 12                        -> 0.1.15-preview.<today>.12   (12 = workflow run number)
#   v0.1.15                           -> 0.1.15-preview.<today>.0    (local build; the app compares commits, see build-mac.sh)
#   v0.1.16-nightly.20261208.5905 3   -> 0.1.16-preview.20261208.5905
set -euo pipefail
TAG="${1:?usage: version.sh <tag> [run number]}"
RUN="${2:-0}"
VERSION="$(echo "${TAG#v}" | sed -E 's/-nightly\./-preview./')"
case "$VERSION" in
  *-preview.*) ;;
  *) VERSION="${VERSION}-preview.$(date -u +%Y%m%d).${RUN}" ;;
esac
echo "$VERSION"
