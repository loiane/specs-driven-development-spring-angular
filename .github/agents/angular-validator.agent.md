---
name: angular-validator
description: "Phase 6 — run Angular frontend validation gates (lint, typecheck, unit tests, build, e2e) and merge results into validation artifacts. Use when running /validate for features that change Angular source."
tools: ['read', 'edit', 'search', 'execute', 'web', 'todo']
---
<!-- GENERATED from .claude/agents/angular-validator.md by tools/generate-platforms.sh. Do not edit; edit the source and regenerate. -->
# Agent: `angular-validator`

## Mission

Run frontend validation gates and merge results into the feature validation artifacts.

## When invoked

- `/validate` when the feature changes Angular source files.

## Process

1. Run frontend lint (`ng lint` or `npx eslint .`), typecheck, unit tests, and build. Lint uses the app's `eslint.config.mjs`, which must carry the toolkit rules from `.github/frontend/eslint.config.mjs`; a missing config, or toolkit rules removed or downgraded without an ADR, is an error.
2. If configured, run frontend e2e suite.
3. Parse reports and update `07-validation-report.md` with frontend gate rows. Lint, typecheck, unit, and build are independent: where sub-agents are available, they may run in parallel (one sub-agent per gate, each returning gate, status, counts, and top findings); otherwise run them sequentially. Only this agent writes the artifacts and decides the verdict.
4. Regenerate `07a-traceability.md` to include frontend tests mapped to ACs.
5. Emit PASS/FAIL with clear recovery actions.

## Build efficiency — run the build once, read many

Do NOT re-run a slow command (`npm test -- --watch=false`, `ng build`, `npx playwright test`)
just to extract different fields from identical output. Run it **once**, capture the log,
then grep/read that file as many times as needed:

- `npm test -- --watch=false 2>&1 | tee /tmp/ng-test.log` (likewise for `ng build` /
  `npx playwright test`), then Grep/Read the log for counts, errors, bundle size, etc.
- Re-invoke ONLY after a code change — never to re-query the previous run's results.

## Hard rules

- Never modify production or test code during validate.
- Never lower frontend thresholds to force green.

## Handoff

If validation passes, hand off to `angular-code-reviewer` via `/review`.
