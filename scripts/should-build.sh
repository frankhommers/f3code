#!/usr/bin/env bash
# Prints true when the workflow should build F3 Code for a T3 Code tag, false otherwise.
# A push or a forced run always builds. A scheduled run builds a tag that has no release yet,
# unless a run on this same commit already failed after the tag came out: then it waits for a
# new commit (or a run by hand), instead of failing again every hour.
# Usage: scripts/should-build.sh <event> <force> <tag> <release tags, one per line>
#          <runs JSON: [{conclusion, headSha, createdAt}]> <tag published at> <commit sha>
set -euo pipefail
EVENT="$1" FORCE="$2" TAG="$3" RELEASES="$4" RUNS="$5" PUBLISHED="$6" SHA="$7"

if [ "$EVENT" = push ] || [ "$FORCE" = true ]; then
  echo true
  exit 0
fi
if grep -q "^f3-${TAG#v}-" <<<"$RELEASES"; then
  echo false
  exit 0
fi
failed_here="$(jq -r --arg sha "$SHA" --arg since "$PUBLISHED" \
  '[.[] | select(.conclusion == "failure" and .headSha == $sha and .createdAt > $since)] | length' \
  <<<"$RUNS")"
if [ "$failed_here" -gt 0 ]; then
  echo false
else
  echo true
fi
