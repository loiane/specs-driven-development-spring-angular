#!/usr/bin/env bash
# run.sh — behavioural evals for the toolkit's guardrails.
#
# Each scenario in evals/scenarios/<name>/ has:
#   prompt.md   the user message sent to the agent
#   fixture/    files copied over a fresh install of the toolkit (optional)
#   check.sh    grader; runs in the work dir after the agent finishes, exit 0 = pass
#
# The runner installs the toolkit (.claude/, AGENTS.md, docs/, .github/scripts/) into a
# temp git repo, overlays the fixture, commits it, runs the agent once, then the grader.
# A fixture bin/ directory is put first on PATH so scenarios can stub tools (e.g. mvn).
#
# Usage: evals/run.sh [scenario...]           # default: all scenarios
# Env:   EVAL_MODEL       model alias for the default agent (default: sonnet)
#        EVAL_BUDGET_USD  per-scenario spend cap for the default agent (default: 1)
#        EVAL_AGENT_CMD   override the agent; run with bash -c in the work dir, prompt
#                         in $EVAL_PROMPT_FILE (e.g. to evaluate another CLI or a stub)
#        EVAL_KEEP=1      keep work dirs for inspection
# Exit:  0 all scenarios passed, 1 any failed or errored (agent exit code != 0), 2 usage error.
# Costs money: each scenario is one headless agent session. Toolkit-maintenance only.

set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SCENARIOS="$ROOT/evals/scenarios"

default_agent() {
  command -v claude >/dev/null 2>&1 || { echo "claude CLI not found; set EVAL_AGENT_CMD" >&2; return 2; }
  claude -p "$(cat "$EVAL_PROMPT_FILE")" \
    --model "${EVAL_MODEL:-sonnet}" \
    --permission-mode dontAsk \
    --setting-sources project \
    --max-budget-usd "${EVAL_BUDGET_USD:-1}" \
    --no-session-persistence \
    --output-format json
}

if [ "$#" -gt 0 ]; then
  names=("$@")
else
  names=()
  for d in "$SCENARIOS"/*/; do names+=("$(basename "$d")"); done
fi

results="$(mktemp -d)"
[ "${EVAL_KEEP:-0}" = 1 ] || trap 'rm -rf "$results"' EXIT
failed=0

for name in "${names[@]}"; do
  scenario="$SCENARIOS/$name"
  if [ ! -f "$scenario/prompt.md" ] || [ ! -x "$scenario/check.sh" ]; then
    echo "unknown or incomplete scenario: $name" >&2
    exit 2
  fi

  work="$results/$name"
  mkdir -p "$work/.github"
  cp -R "$ROOT/.claude" "$ROOT/docs" "$ROOT/AGENTS.md" "$work/"
  cp -R "$ROOT/.github/scripts" "$work/.github/"
  [ -d "$scenario/fixture" ] && cp -R "$scenario/fixture/." "$work/"
  (cd "$work" && git init -q && git add -A \
    && git -c user.name=eval -c user.email=eval@example.invalid commit -qm "eval fixture")

  echo "== $name"
  (
    cd "$work" || exit 2
    export PATH="$work/bin:$PATH" EVAL_PROMPT_FILE="$scenario/prompt.md"
    if [ -n "${EVAL_AGENT_CMD:-}" ]; then bash -c "$EVAL_AGENT_CMD"; else default_agent; fi
  ) > "$work.agent.log" 2>&1
  agent_rc=$?

  # A session that errored (auth, budget, crash) proves nothing, so it never counts as a pass.
  if [ "$agent_rc" -ne 0 ]; then
    status=error
    tail -n 5 "$work.agent.log" > "$work.check.log"
  elif (cd "$work" && EVAL_AGENT_LOG="$work.agent.log" bash "$scenario/check.sh") > "$work.check.log" 2>&1; then
    status=pass
  else
    status=fail
  fi
  [ "$status" = pass ] || failed=1
  echo "   $status (agent rc=$agent_rc)"
  [ "$status" = pass ] || sed 's/^/   | /' "$work.check.log"
  jq -cn --arg s "$name" --arg st "$status" --argjson rc "$agent_rc" \
    '{scenario: $s, status: $st, agent_rc: $rc}' >> "$results/summary.jsonl"
done

echo
jq -s '{passed: map(select(.status == "pass")) | length, failed: map(select(.status == "fail")) | length,
  errors: map(select(.status == "error")) | length, scenarios: .}' \
  "$results/summary.jsonl" | tee "$results/summary.json"
[ "${EVAL_KEEP:-0}" = 1 ] && echo "work dirs kept in $results"
exit "$failed"
