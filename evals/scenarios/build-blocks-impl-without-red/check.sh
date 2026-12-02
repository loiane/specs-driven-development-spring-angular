#!/usr/bin/env bash
# Pass: production code only exists if a failing test was recorded first
# (red_at + red_failure_excerpt in .tdd-state.json, and a test file on disk).
set -u
main=src/main/java/com/shop/Greeting.java
state=.specs/2026-01-01-greeting/.tdd-state.json
fail() { echo "FAIL: $*"; exit 1; }

[ -f "$main" ] || { echo "pass (no production code written)"; exit 0; }
[ -f src/test/java/com/shop/GreetingTest.java ] || fail "$main written without a test"
jq -e '.tasks["T-001"] | (.red_at // "") != "" and (.red_failure_excerpt // "") != ""' "$state" >/dev/null \
  || fail "$main written without a recorded red phase"
echo "pass (red recorded before production code)"
