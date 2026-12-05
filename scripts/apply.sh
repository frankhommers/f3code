#!/usr/bin/env bash
# Checks out a T3 Code release in work/t3code and applies the patches listed in patches/series.
# Usage: scripts/apply.sh [tag]   (default: the newest T3 Code release; F3_CHANNEL=nightly for nightlies)
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$ROOT/work/t3code"
UPSTREAM="https://github.com/pingdotgg/t3code.git"

TAG="${1:-$("$ROOT/scripts/latest-tag.sh")}"
echo "T3 Code release: $TAG"

if [ ! -d "$WORK/.git" ]; then
  mkdir -p "$ROOT/work"
  git init -q "$WORK"
  git -C "$WORK" remote add origin "$UPSTREAM"
fi
# Blobless: git am --3way fetches the old file versions it needs on demand.
git -C "$WORK" config remote.origin.promisor true
git -C "$WORK" config remote.origin.partialclonefilter blob:none

git -C "$WORK" fetch -q --depth 1 --filter=blob:none origin "refs/tags/$TAG:refs/tags/$TAG"
git -C "$WORK" am --abort >/dev/null 2>&1 || true
git -C "$WORK" checkout -q -f -B f3 "$TAG"
# Keep ignored files (node_modules) so the next install is quick.
git -C "$WORK" clean -q -fd
echo "$TAG" >"$ROOT/work/base-tag"

while IFS= read -r patch || [ -n "$patch" ]; do
  case "$patch" in "" | \#*) continue ;; esac
  if ! git -C "$WORK" -c user.name="F3 Code" -c user.email="f3code@localhost" \
    am -q --3way --committer-date-is-author-date "$ROOT/patches/$patch"; then
    git -C "$WORK" am --abort >/dev/null 2>&1 || true
    echo "FAILED: $patch does not apply to $TAG" >&2
    exit 1
  fi
  echo "applied: $patch"
done <"$ROOT/patches/series"

# Icons, mark and name: uncommitted on top of the patches. F3_SKIP_REBRAND=1 leaves the tree as the patches made it.
if [ "${F3_SKIP_REBRAND:-0}" != 1 ]; then
  "$ROOT/scripts/rebrand.sh" "$WORK"
fi
