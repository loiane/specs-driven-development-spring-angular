#!/usr/bin/env bash
# run-claude-hook.sh <hook-script>
# Devin CLI adapter for the toolkit's Claude Code hooks in .claude/hooks/.
#
# Devin's hook protocol matches Claude Code's (JSON on stdin, exit 2 = block), but its
# tool names and inputs differ: edits arrive as `edit`, `write` or `apply_patch`, and
# DEVIN_PROJECT_DIR replaces CLAUDE_PROJECT_DIR. This adapter:
#   - exports CLAUDE_PROJECT_DIR from DEVIN_PROJECT_DIR,
#   - normalises the edited path into tool_input.file_path, and
#   - for apply_patch, runs the hook once per file named in the patch and blocks if
#     any run blocks. A patch whose files cannot be read is blocked (fail closed),
#     so edits never bypass the TDD and scope hooks.

set -euo pipefail

hook="${1:?usage: run-claude-hook.sh <hook-script>}"
root="$(cd "$(dirname "$0")/../.." && pwd)"
export CLAUDE_PROJECT_DIR="${CLAUDE_PROJECT_DIR:-${DEVIN_PROJECT_DIR:-$root}}"
script="$root/.claude/hooks/$hook"

command -v jq >/dev/null 2>&1 || {
  echo "BLOCKED: jq is required by .claude/hooks (install jq). Refusing to fail open." >&2
  exit 2
}
[ -f "$script" ] || { echo "BLOCKED: hook not found: $script" >&2; exit 2; }

input="$(cat)"
tool="$(printf '%s' "$input" | jq -r '.tool_name // empty')"

if [ "$tool" != apply_patch ]; then
  printf '%s' "$input" \
    | jq -c '.tool_input = ((.tool_input // {}) + (
        ((.tool_input // {}) | .file_path // .path // .filePath // .target_file // .file) as $p
        | if $p then {file_path: $p} else {} end))' \
    | bash "$script"
  exit $?
fi

# apply_patch: collect "*** Add File:", "*** Update File:", "*** Delete File:" and
# "*** Move to:" targets from whichever string field carries the patch.
paths="$(printf '%s' "$input" \
  | jq -r '[.tool_input | .. | strings] | join("\n")' \
  | sed -nE 's/^\*\*\* (Add File|Update File|Delete File|Move to): (.+)$/\2/p' \
  | sort -u)"
if [ -z "$paths" ]; then
  echo "BLOCKED: could not read the file list from apply_patch; use the edit or write tool instead." >&2
  exit 2
fi

worst=0
while IFS= read -r path; do
  rc=0
  printf '%s' "$input" \
    | jq -c --arg p "$path" '.tool_input = {file_path: $p}' \
    | bash "$script" || rc=$?
  if [ "$rc" -eq 2 ]; then
    worst=2
  elif [ "$rc" -ne 0 ] && [ "$worst" -eq 0 ]; then
    worst=$rc
  fi
done <<< "$paths"
exit "$worst"
