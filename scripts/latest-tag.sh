#!/usr/bin/env bash
# Prints the newest T3 Code tag on a channel: F3_CHANNEL=release (default) or nightly.
set -euo pipefail
case "${F3_CHANNEL:-release}" in
  nightly) pattern='v*-nightly.*' ;;
  release) pattern='v[0-9]*' ;;
  *) echo "F3_CHANNEL must be nightly or release" >&2; exit 1 ;;
esac
git ls-remote --tags --refs https://github.com/pingdotgg/t3code.git "$pattern" |
  sed 's#.*refs/tags/##' | grep -E "$([ "${F3_CHANNEL:-release}" = release ] && echo '^v[0-9]+\.[0-9]+\.[0-9]+$' || echo .)" |
  LC_ALL=C sort -V | tail -1
