---
agent: agent
description: Run /validate — see .github/prompts/validate.prompt.md for the authoritative spec.
tools: ['read', 'edit', 'search', 'execute', 'todo']
---
<!-- GENERATED from .claude/commands/validate.md by tools/generate-platforms.sh. Do not edit; edit the source and regenerate. -->
# /validate

**Phase:** 5 — validate (run the harness)
**Owning agent:** `.github/agents/spring-validator.agent.md`
**Skills used:** `harness-report-parsing`, `jacoco-coverage-policy`, `pit-mutation-tuning`, `requirements-traceability`, `archunit-rules`

## Stack routing

| Changed source | Agent |
|---|---|
| Java/Kotlin only | `spring-validator` (this agent) |
| Angular (`.ts`, `.html`, `.scss`) only | `angular-validator` |
| Both | Run both validators — in parallel where sub-agents are available, otherwise backend first — and merge results into a single `07-validation-report.md` |

Determine scope from `04-tasks.md` file lists or `git diff --name-only`. If only frontend files changed, delegate entirely to `angular-validator`.

## Purpose

Run the full 10-layer harness, parse the output, and write `07-validation-report.md` with a single `PASS` / `FAIL` verdict.

## Inputs

- `<feature-id>` (optional; if omitted, reports across all changes since `origin/main`).

## Reads

- `.github/scripts/harness.sh`, `.github/scripts/check-new-code-coverage.sh`, `.github/scripts/traceability.sh`.
- `target/harness-summary.json` (after the run).
- `01-spec.md`, `04-tasks.md`, `06-test-plan.md` (for AC mapping).

## Writes

- `.specs/<feature-id>/07-validation-report.md`
- `.specs/<feature-id>/07a-traceability.md` (regenerated)
- `target/harness-summary.json`, `target/new-code-coverage.json`

## Process

1. Run `.github/scripts/harness.sh --report > /dev/null` (writes `target/harness-summary.json`). Exit code 1 means a gate failed — the summary is still written, so keep going and report the failure. Exit code 2 means a prerequisite is missing; stop and report it.
2. Run `.github/scripts/check-new-code-coverage.sh` (must be ≥ 95% of the executable lines added or changed since the merge base with `origin/main`, including uncommitted and untracked files).
3. Run `.github/scripts/traceability.sh <feature-id>`. Any AC with zero tests = FAIL.
   Steps 2–3 and report parsing only read files the harness already wrote, so they may fan out to read-only sub-agents (see `spring-validator` § *Parallel report parsing*). Never run the build more than once.
4. Aggregate the 10 gates plus the new-code-coverage and traceability checks. Verdict is `PASS` only if every gate is `pass` (mutation may be `warn` if explicitly justified in the report).
5. Write `07-validation-report.md` with: verdict, gate table, top failing items, links to artifacts, recommended next action.

## Refuse if

- `04-tasks.md` shows any task not `done`.
- The harness was bypassed (e.g. local cache showed stale results) — always re-run.
- `forbid-skip-flags.sh` would have blocked the underlying Maven invocation.

## Done when

`07-validation-report.md` exists with a clear verdict. If `PASS`, point the user to `/review`. If `FAIL`, list the smallest set of `/build` or `/test` actions needed to recover.
