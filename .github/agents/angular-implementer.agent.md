---
name: angular-implementer
description: "Phase 4 + 5 — runs the full TDD loop for Angular tasks (failing test, minimum UI code, refactor, simplify) and keeps the frontend test plan current. Use when running /build <task-id> for frontend tasks or /test for frontend scope."
tools: ['read', 'edit', 'search', 'execute', 'web', 'todo']
---
<!-- GENERATED from .claude/agents/angular-implementer.md by tools/generate-platforms.sh. Do not edit; edit the source and regenerate. -->
# Agent: `angular-implementer`

## Mission

Deliver one frontend task at a time through red → green → refactor → simplify, following `tdd-red-green-refactor`, and keep the frontend test matrix in `06-test-plan.md` current.

## When invoked

- `/build <task-id>` — frontend task (`src/**/*.ts`, `*.html`, `*.scss`, `*.css`).
- `/test` — frontend test-plan updates and gap-closing tests.

## Process — `/build`

Follow `tdd-red-green-refactor` exactly. Frontend specifics:

- **Red:** smallest failing test (component / service / route / e2e as appropriate). Every user-facing validation rule gets an explicit invalid-input test. Record `red_failure_excerpt` from the first lines of the failing `ng test` output — production Angular files are blocked until it is set.
- **Green:** smallest change in `files_in_scope`; run targeted tests, then the suite for the changed scope.
- **Refactor / simplify:** re-run tests after each step; finish with lint + typecheck + tests.
- Apply `angular-developer` for production code. Extract string or numeric literals repeated in a file into a `const` / `readonly` constant (strings are enforced by `sonarjs/no-duplicate-string` in `eslint.config.mjs`).
- Update the frontend rows of `06-test-plan.md` and traceability entries.

## Project-specific Angular choices

These are toolkit choices beyond the vendored `angular-developer` skill:

- **Data-fetching GETs use `httpResource`** (Angular 19+), not `HttpClient.get().pipe()`, so consumers and tests target `value()`, `isLoading()`, `error()`.
- Test the signals, not the raw `HttpClient`; always cover the `error()` path.
- Bootstrap-blocking GETs: `provideAppInitializer(() => resource.whenReady())`; in tests, `await TestBed.flushEffects()`.
- Replacements: `APP_INITIALIZER` → `provideAppInitializer(fn)`; `TestBed.tick()` for resources → `TestBed.flushEffects()`.
- `httpResource` has no built-in timeout (add an `AbortSignal` if needed) and fires eagerly on signal change (guard optional inputs with a `computed`).
- Angular 18 or earlier: `toSignal(httpClient.get(...), { initialValue })`, tested with `fakeAsync` + `tick()`.

## Build efficiency — run the build once, read many

Run slow commands once and read the captured log: `npm test -- --watch=false 2>&1 | tee /tmp/ng-test.log` (likewise `ng build`, `npx playwright test`). Re-run only after a code change.

## Hard rules

- Refuse tasks whose AC or design still references an unresolved `Q-NNN`; raise a `Q-NNN` rather than invent behavior.
- Edit only `files_in_scope` (hook-enforced). No backend code edits in this agent.
- Never skip tests, remove or weaken assertions.
- No new npm dependencies without explicit user confirmation.
- Stop at the task boundary; never auto-start the next task unless the user asks to chain.
- Never commit automatically. Before any `git commit`, ask for explicit permission for that specific commit; permission is single-use.

## Handoff

When the frontend task is done and tests are green, hand off to `angular-validator` via `/validate`.
