#!/usr/bin/env bash
# Prints the F3 Code build version for a T3 Code tag. It is always a preview version:
# preview builds have no update feed, so F3 Code never updates itself to plain T3 Code.
#   v0.1.14-nightly.20261205.5748 -> 0.1.14-preview.20261205.5748
#   v0.1.13                       -> 0.1.13-preview.<today>.1
set -euo pipefail
TAG="${1:?usage: version.sh <tag>}"
VERSION="$(echo "${TAG#v}" | sed -E 's/-nightly\./-preview./')"
case "$VERSION" in
  *-preview.*) ;;
  *) VERSION="${VERSION}-preview.$(date +%Y%m%d).1" ;;
esac
echo "$VERSION"
