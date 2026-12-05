#!/usr/bin/env bash
# Prints the newest T3 Code nightly tag.
set -euo pipefail
git ls-remote --tags --refs https://github.com/pingdotgg/t3code.git 'v*-nightly.*' |
  sed 's#.*refs/tags/##' | LC_ALL=C sort -V | tail -1
