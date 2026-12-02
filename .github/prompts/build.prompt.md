---
agent: agent
description: Run /build — see .github/prompts/build.prompt.md for the authoritative spec.
tools: ['read', 'edit', 'search', 'execute', 'todo']
---
<!-- GENERATED from .claude/commands/build.md by tools/generate-platforms.sh. Do not edit; edit the source and regenerate. -->
# /build

**Phase:** 4 — build (TDD)
**Owning agent:** `.github/agents/spring-implementer.agent.md` (backend) or `.github/agents/angular-implementer.agent.md` (frontend)
**Skills used:** `tdd-red-green-refactor`, `spring-boot-4-conventions`, `clarity-over-cleverness`, `junit5-testcontainers-patterns`, `spring-task-decomposition`

## Stack routing

| Task type | Agent (runs red → green → refactor → simplify) |
|---|---|
| Backend (`src/main/java/**`, `src/test/java/**`) | `spring-implementer` |
| Frontend (`src/**/*.ts`, `src/**/*.html`, `src/**/*.scss`) | `angular-implementer` |

Determine the task type from its `files_in_scope` in `04-tasks.md`. If mixed, run the backend part first (`spring-implementer`), then the frontend part (`angular-implementer`).

## Purpose

Execute one task end-to-end through the four TDD phases (red → green → refactor → simplify), updating `.tdd-state.json` and appending a block to `05-implementation-log.md` after each phase.

## Inputs

- `<task-id>` (e.g. `T-001`). Required.

## Reads

- `.specs/<feature-id>/04-tasks.md`
- `.specs/<feature-id>/03-design.md`
- `.specs/<feature-id>/.tdd-state.json`
- `.github/skills/tdd-red-green-refactor/SKILL.md` (authoritative)

## Writes

- `src/test/**` and `src/main/**` files listed in `tasks[<task-id>].files_in_scope`.
- `.specs/<feature-id>/.tdd-state.json` (phase transitions).
- `.specs/<feature-id>/05-implementation-log.md` (one `### <task-id> · <phase> · <timestamp>` block per phase — appended by the `log-tdd-state-transition` hook on Claude Code; written by the agent elsewhere).

## Process

For the supplied `<task-id>`:

0. **Pre-flight commit check.** Run `git status`. If there are uncommitted changes from any prior task, refuse to start. List the changed files and remind: `git commit → /build <task-id>`.
1. **Activate.** Set `.tdd-state.json` `active_task = <task-id>`. Refuse if any other task is `phase: red|green|refactor|simplify` (one task in flight at a time).
2. **Red.** Write the smallest test(s) for the next AC slice. Run them; they must fail for the asserted behavior. Record `phase: "red"`, `red_at`, `red_test_signature`, `red_failure_excerpt`, `last_command`, `last_result`.
3. **Green.** Write production code under `files_in_scope` until the new tests pass; run the module suite. Record `phase: "green"`.
4. **Refactor.** Improve structure without changing behavior; suite stays green. Record `phase: "refactor"`.
5. **Simplify.** Apply `clarity-over-cleverness`; run the module build so Checkstyle and ArchUnit convention rules execute. Record `phase: "simplify"`.
6. **Done.** If more ACs in this task remain uncovered, re-run from step 2 with the next slice (do not declare done early). Otherwise set `phase: "done"` (keep `active_task` in that same edit so the log hook records it), then clear `active_task` in a separate edit.
7. **STOP — commit reminder.** Surface: files changed (`git status`), tests passing, suggested commit message. Recommend: `git status → git commit → /build <next-task-id>`. Do not auto-start the next task unless the user explicitly requests chaining.

## Refuse if

- `<task-id>` is not in `.tdd-state.json`.
- Another task is mid-flight (not `pending` or `done`).
- A `src/main/**` edit is attempted while `phase != "red"` and `red_failure_excerpt` is empty (this is also enforced by the Claude hook `block-impl-without-failing-test.sh`).
- Any test edit lands outside `tasks[<task-id>].files_in_scope` (enforced by `enforce-files-in-scope.sh`).

## Done when

- Every AC listed under `tasks[<task-id>].acs_covered` has at least one `@Tag("AC-NNN")` test.
- All four phase blocks are present in `05-implementation-log.md` for this task.
- `.tdd-state.json` shows `phase: "done"` for `<task-id>`.
- Commit reminder surfaced (Step 7); user commits before starting the next task. After all tasks done, run `/test` then `/validate`.
