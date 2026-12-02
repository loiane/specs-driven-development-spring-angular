#!/usr/bin/env bash
# log-tdd-state-transition.sh
# Claude PostToolUse Edit|Write hook.
#
# When .tdd-state.json changes the active task's phase, this hook:
#   1. appends a one-line audit entry to .specs/<feature>/.tdd-audit.log, and
#   2. appends the mechanical log block for that phase to 05-implementation-log.md
#      (heading, timestamp, and the command/result/excerpt recorded in the state file),
#      so the agent only has to add its own rationale under the block.
# Edits that do not change the phase (e.g. updating files_in_scope) are not logged twice.
#
# When 05-implementation-log.md itself is edited, a one-line audit entry is written.

set -euo pipefail

command -v jq >/dev/null 2>&1 || exit 0
cd "${CLAUDE_PROJECT_DIR:-.}"

input="$(cat)"
file_path="$(echo "$input" | jq -r '.tool_input.file_path // .tool_input.path // empty')"
[ -z "$file_path" ] && exit 0

ts="$(date -u +%Y-%m-%dT%H:%M:%SZ)"

# append_log_block <state-file> <log-file> <task> <phase>
append_log_block() {
  local state="$1" log="$2" task="$3" phase="$4" field value separator=""
  [ -s "$log" ] && separator=$'\n'
  {
    printf '%s' "$separator"
    echo "### $task · $phase · $ts"
    echo
    for field in red_test_signature last_command last_result; do
      [ "$phase" != red ] && [ "$field" = red_test_signature ] && continue
      value="$(jq -r --arg t "$task" --arg f "$field" '.tasks[$t][$f] // empty' "$state")"
      [ -n "$value" ] && printf -- "- %s: \`%s\`\n" "$field" "$value"
    done
    if [ "$phase" = red ]; then
      value="$(jq -r --arg t "$task" '.tasks[$t].red_failure_excerpt // empty' "$state")"
      if [ -n "$value" ]; then
        echo "- red_failure_excerpt:"
        echo
        echo '```text'
        printf '%s\n' "$value" | head -n 10
        echo '```'
      fi
    fi
  } >> "$log"
}

case "$file_path" in
  *.specs/*/.tdd-state.json)
    feature_dir="$(dirname "$file_path")"
    audit="$feature_dir/.tdd-audit.log"
    log="$feature_dir/05-implementation-log.md"
    active="$(jq -r '.active_task // "?"' "$file_path" 2>/dev/null || echo '?')"
    phase="$(jq -r --arg t "$active" '.tasks[$t].phase // "?"' "$file_path" 2>/dev/null || echo '?')"

    previous=""
    if [ -f "$audit" ]; then
      previous="$(grep -E " task=$active phase=" "$audit" | tail -n 1 | sed -E 's/.* phase=//' || true)"
    fi
    [ "$phase" = "$previous" ] && exit 0

    echo "$ts task=$active phase=$phase" >> "$audit"
    case "$phase" in
      red|green|refactor|simplify|done) append_log_block "$file_path" "$log" "$active" "$phase" ;;
    esac
    ;;
  *.specs/*/05-implementation-log.md)
    feature_dir="$(dirname "$file_path")"
    audit="$feature_dir/.tdd-audit.log"
    last_block="$(grep -E '^### T-' "$file_path" | tail -n 1 || true)"
    echo "$ts log_block=$last_block" >> "$audit"
    ;;
esac

exit 0
