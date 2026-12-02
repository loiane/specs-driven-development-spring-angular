# Definition of Done — per task (`/build <task-id>`)

A task is **done** only when ALL of the following are true.

## Red

- [ ] At least one new test exists with the task's `Test-IDs`.
- [ ] The new test(s) ran and **failed for the expected reason** (assertion mismatch, NPE, missing endpoint — not a compile error masked as a failure).
- [ ] `.specs/<feature-id>/.tdd-state.json` records `red_at`, `red_test_signature`, and `red_failure_excerpt`.
- [ ] A `red` block exists in `05-implementation-log.md` (hook-written on Claude Code; agent-written elsewhere).

## Green

- [ ] Production code edits stayed within `Files in scope` for the task.
- [ ] No extra features or speculative abstractions were added.
- [ ] All new test(s) now pass and the module suite is green.

## Refactor + Simplify

- [ ] The full module suite (`mvn -q verify -pl <module>`) is green.
- [ ] The clarity-over-cleverness pass ran and the suite is still green.
- [ ] `refactor`, `simplify`, and `done` blocks exist in `05-implementation-log.md`.

## Quality

- [ ] No `@Disabled` test introduced without a `# DisabledReason: <link>` comment.
- [ ] No assertion removed.
- [ ] No coverage threshold lowered.
- [ ] Spotless, Checkstyle, and ArchUnit (`ConventionsTest`) are green.

## Traceability

- [ ] Every new test carries `@Tag("AC-NNN")` and a `@DisplayName`.
- [ ] The task entry in `04-tasks.md` is marked `done` with the implementing commit SHA.

## Forbidden

- [ ] No `git commit` was attempted; commits only happen after `/review` approves.
- [ ] No `mvn -DskipTests`, `-Dpit.skip`, `-Dcheckstyle.skip`, `--no-verify` was used.
