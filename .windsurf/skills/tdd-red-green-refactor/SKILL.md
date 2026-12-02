---
name: tdd-red-green-refactor
description: Strict red/green/refactor/simplify discipline for the `/build <task-id>` command. Use when implementing any task in Phase 4. The agent must NOT write production code without a failing test recorded in `.tdd-state.json`.
when_to_use:
  - Phase 4 — every task, every time.
  - Whenever the agent is about to edit `src/main/**` or Angular production source.
authoritative_references:
  - .windsurf/checklists/implementation-dod.md
  - .windsurf/templates/implementation-log.template.md
---

# TDD: red / green / refactor / simplify

One agent per stack (`spring-implementer`, `angular-implementer`) runs the whole loop. The invariant that matters — **a test is observed failing for the right reason before production code changes** — is enforced mechanically by the `block-impl-without-failing-test` hook (Claude Code) and the production-code guardrail (Copilot, Windsurf), not by splitting the work across agents.

## State and log

`.specs/<id>/.tdd-state.json` is the source of truth. For the active task record:

```json
{ "active_task": "T-001", "tasks": { "T-001": {
  "phase": "red",
  "red_at": "2026-04-18T10:00:00Z",
  "red_test_signature": "com.example.XTest#rejectsExpiredCard",
  "red_failure_excerpt": "AssertionFailedError: expected 400 but was 200",
  "last_command": "mvn -q -Dtest=XTest#rejectsExpiredCard test",
  "last_result": "1 test, 1 failure (expected)",
  "files_in_scope": ["src/main/java/.../X.java", "src/test/java/.../XTest.java"]
} } }
```

Every phase change appends a block to `05-implementation-log.md` (`### T-001 · <phase> · <timestamp>` plus command, result, and — for red — the first 10 lines of the failure).

- **Claude Code:** the `log-tdd-state-transition` hook writes that block from the state file. Do not duplicate it; add only a short `Notes:` line under it when there is a decision worth recording (a design trade-off, a surprising failure, a `Q-NNN` raised).
- **Copilot / Windsurf (no hooks):** write the same block yourself in the same format.

## The loop (per task)

1. **Red.** Write the smallest test(s) that assert the task's ACs. Choose scope per `junit5-testcontainers-patterns` (unit ≺ slice ≺ IT). Run only those tests. They must fail **for the asserted behavior** — not a compile error or typo. Record `phase: red`, `red_at`, `red_test_signature`, `red_failure_excerpt`.
2. **Green.** Write production code in `files_in_scope` until the new tests pass, then run the module suite. No speculative features, interfaces with one implementation, config options with one caller, or parameters "for later". Record `phase: green`.
3. **Refactor.** Improve structure with the suite green: remove duplication, move logic to the right layer, rename. Do not change behavior, public signatures, or test assertions. Record `phase: refactor`.
4. **Simplify.** Apply `clarity-over-cleverness`. Run the module build (`mvn -q verify -pl <module>` or the Angular equivalent) so Checkstyle and ArchUnit convention rules run. Record `phase: simplify`, then `phase: done`.

A task covering several ACs may loop red → simplify more than once; each loop gets its own blocks.

## Mechanically enforced — don't restate, just keep the build green

- Repeated string literals → Checkstyle `MultipleStringLiterals`.
- `@DisplayName` on every test, `@Validated` controllers, `@Valid` request bodies, no `Pageable` parameters → ArchUnit `ConventionsTest` (see `archunit-rules`).
- Skip flags, out-of-scope edits, production edits without red → hooks.

## Stop at the task boundary

When `phase: done`, **stop**. Surface: files changed (`git status`), suite result, and a suggested commit message (e.g. `feat(gift-card): T-001 apply gift card to order`). Recommend `git status → git commit → /build <next-task-id>`.

The next `/build` refuses to start while a previous task's changes are uncommitted. The user may explicitly ask to chain tasks ("continue without committing"); respect that. If the user asks the agent to run `git commit`, ask for explicit permission immediately before that specific commit — permission is single-use.

## Never

- Write a test that already passes and call it red.
- Delete a test, remove or weaken an assertion, or edit an existing assertion to match new behavior.
- Add a method whose only caller is a tautological test — raise a `Q-NNN` design gap instead.
- Mark a task `done` without a red block preceding its green block.
