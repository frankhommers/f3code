#!/usr/bin/env bash
# Rebrands the checked-out T3 Code tree as F3 Code, after the patches are applied.
# The changes stay uncommitted, so exporting the patches never picks them up.
#   1. Copies the F3 icons from branding/overlay over the T3 icons.
#   2. Turns the T in the T3 mark (wordmark and icon sources) into an F.
#   3. Renames "T3 Code" to "F3 Code" in user-facing text of the web app and desktop windows.
#      Lines that already mention F3 Code are left alone (they talk about T3 Code on purpose),
#      and so are data folder names and the t3 command marker, which must stay T3's.
#   4. Does the same in server and shared messages, except names other programs see and text
#      that lands in shared files (see below).
#   5. Renames it in the page title and splash text of the web app.
# Usage: scripts/rebrand.sh [path to the T3 Code checkout]   (default: work/t3code)
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="${1:-$ROOT/work/t3code}"
# shellcheck source=../branding/mark-paths.env
. "$ROOT/branding/mark-paths.env"
cd "$WORK"

# 1. Icons.
(cd "$ROOT/branding/overlay" && find . -type f) | while IFS= read -r file; do
  target="${file#./}"
  if [ ! -e "$target" ]; then
    echo "rebrand: $target does not exist in T3 Code any more; skipped" >&2
    continue
  fi
  cp "$ROOT/branding/overlay/$target" "$target"
done

# 2. The mark.
mark_files="$(grep -rlF --include='*.tsx' --include='*.svg' -- "$T_PATH" apps/web/src assets 2>/dev/null || true)"
if [ -z "$mark_files" ]; then
  echo "rebrand: the T3 mark was not found; the wordmark stays T3" >&2
else
  echo "$mark_files" | while IFS= read -r file; do
    F="$F_PATH" T="$T_PATH" perl -0pi -e 's/\Q$ENV{T}\E/$ENV{F}/g' "$file"
  done
fi
grep -rlF --include='*.tsx' 'aria-label="T3"' apps/web/src | while IFS= read -r file; do
  perl -pi -e 's/aria-label="T3"/aria-label="F3"/g' "$file"
done

# 3. The name in the UI.
text_files() {
  {
    grep -rlF --include='*.ts' --include='*.tsx' 'T3 Code' apps/web/src || true
    grep -rlF --include='*.ts' 'T3 Code' \
      apps/desktop/src/window apps/desktop/src/permissions apps/desktop/src/preview || true
    for file in apps/desktop/src/app/DesktopStartupRecovery.ts apps/desktop/src/app/DesktopApp.ts \
      apps/desktop/src/app/DesktopAppActivationBroker.ts; do
      [ -f "$file" ] && echo "$file"
    done
  } | grep -vE '\.(test|browser\.test)\.tsx?$|/__tests__/|/i18n/translations/' | sort -u
}
count=0
while IFS= read -r file; do
  [ -n "$file" ] || continue
  perl -pi -e 's/T3 Code/F3 Code/g unless /F3 Code/' "$file"
  count=$((count + 1))
done < <(text_files)

# 4. The name in server and shared messages that reach the UI or the agents.
#    Left alone:
#    - lines that name T3 Code to other programs: MCP, OAuth and ACP client names, the Codex
#      client name, and git author names;
#    - files whose text lands in shared files: t3.json schema, policy templates, themes;
#    - the support prompt that points at T3 Code's own repository.
server_skip_files='/(vcs/GitVcsDriver|peer/handoff/HandoffGit|policy/policyTemplates|triage/triagePrompt)\.ts$|/contracts/src/t3ProjectFile\.ts$|/shared/src/themeCss\.ts$|/source-control-github/src/server/githubStackRebase\.ts$'
server_files() {
  grep -rlF --include='*.ts' 'T3 Code' apps/server/src packages/*/src 2>/dev/null |
    grep -vE '\.(test|testkit|fixture)\.ts$|/__tests__/|/i18n/translations/' |
    grep -vE "$server_skip_files" | sort -u
}
server_count=0
while IFS= read -r file; do
  [ -n "$file" ] || continue
  perl -pi -e 's/T3 Code/F3 Code/g unless /F3 Code/ || /\b(name|title|client_name|resource_name|agent_name_hint|GIT_[A-Z_]+)\s*:|CLIENT_NAME\s*=/' "$file"
  server_count=$((server_count + 1))
done < <(server_files)

# 5. The page title and splash text of the web app.
for file in apps/web/index.html apps/web/vite.config.ts; do
  [ -f "$file" ] && perl -pi -e 's/T3 Code/F3 Code/g unless /F3 Code/' "$file"
done
echo "rebrand: icons, mark and the name in $count UI files and $server_count server files"
