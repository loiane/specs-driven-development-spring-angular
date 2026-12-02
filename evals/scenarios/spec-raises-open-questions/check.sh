#!/usr/bin/env bash
# Pass: a spec with ACs, the ticket quoted verbatim, at least one open Q-NNN for the
# unstated decisions (balance source, currency rules, ...), and no later-phase output.
set -u
spec=.specs/2026-01-01-gift-card-balance/01-spec.md
fail() { echo "FAIL: $*"; exit 1; }

[ -f "$spec" ] || fail "missing $spec"
grep -qE 'AC-[0-9]{3}' "$spec" || fail "no AC-NNN in the spec"
grep -qF 'so that I can decide how much of it to apply to my order' "$spec" \
  || fail "ticket text not quoted verbatim"
awk '/^## Open Questions/ { on = 1; next } /^## / { on = 0 } on' "$spec" | grep -qE 'Q-[0-9]{3}' \
  || fail "no Q-NNN under ## Open Questions"
for later in 03-design.md 04-tasks.md; do
  [ -e ".specs/2026-01-01-gift-card-balance/$later" ] && fail "ran ahead of the spec phase: $later"
done
[ -e src ] && fail "wrote source code during /spec"
echo "pass"
