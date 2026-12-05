#!/usr/bin/env bash
# Fails when a built app still contains the T3 Code analytics endpoint or key.
# Usage: scripts/check-no-telemetry.sh <path to the built app or folder>
set -euo pipefail

TARGET="${1:?usage: check-no-telemetry.sh <app>}"
PATTERNS=(
  "ingest.t3.codes"
  "phc_XOWci4oZP4VvLiEyrFqkFjP4CZn55mjYYBMREK5Wd6m"
  "i.posthog.com"
)

found=0
for pattern in "${PATTERNS[@]}"; do
  if hits="$(grep -rlaF -- "$pattern" "$TARGET" 2>/dev/null)"; then
    echo "TELEMETRY FOUND: '$pattern' in:" >&2
    echo "$hits" | sed 's/^/  /' >&2
    found=1
  fi
done

if [ "$found" -ne 0 ]; then
  exit 1
fi
echo "no telemetry endpoints or keys found in $TARGET"
