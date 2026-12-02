# AGENTS.md — spec-driven Spring Boot + Angular

This repository uses a seven-phase, spec-driven workflow: spec → spec review → design + tasks → build (TDD) → test → validate → code review, with an optional ship phase. Feature artifacts live in `.specs/<feature-id>/`. These rules apply to every agent and every request.

## Read first

- `docs/methodology.md` — the phases and who owns each one.
- `docs/artifact-contract.md` — the `.specs/<feature-id>/` file layout and `.tdd-state.json`.
- `docs/spec-format.md` — `AC-NNN` acceptance criteria and `Q-NNN` open questions.
- Skills and templates: `.claude/`, `.github/`, or `.windsurf/` (same content per platform).

## Spec, review, design, and tasks (phases 1–3)

- Never invent requirements or silent defaults (DB engine, auth, error envelope, pagination, units, currency, retention). Write a `Q-NNN` under `## Open Questions` and stop for the user.
- A `Q-NNN` may carry `Proposed default:` and `Rationale:` sub-bullets. It stays open until the user answers, individually or with "accept all proposed".
- Quote source tickets verbatim. `AC-NNN`, `T-NNN`, and `Q-NNN` IDs are never renumbered.
- Each task in `04-tasks.md` is one vertical slice with `AC-IDs`, `Test-IDs`, and `Files in scope`.

## Build (phase 4)

- TDD only: no production edit until `.specs/<feature>/.tdd-state.json` records a failing test for the active task (`red_at` and a non-empty `red_failure_excerpt`).
- Edit only the active task's `Files in scope`. Stop at the task boundary.
- Never use `-DskipTests`, `-Dpit.skip`, `-Dcheckstyle.skip`, `-Dspotbugs.skip`, or `--no-verify`. Never delete a test, remove an assertion, or lower a coverage threshold.
- `@Disabled` needs a `# DisabledReason: <link>` comment on the line above.
- Append one block per phase transition to `05-implementation-log.md` (`### T-NNN · <phase> · <timestamp>`), unless a hook already does it.

## Validate and review (phases 6–7)

- Never modify production code or tests. A skipped test without a reason, or a missing report for a configured layer, is an error. Every waiver references an ADR.

## Code conventions

- Spring Boot 4 / Java 25: constructor injection, records for DTOs, package by feature (`api/`, `api/dto/`, private `model/`, `repository/`, `service/`), `RestClient` / `@HttpExchange`, `@MockitoBean`, slice tests before `@SpringBootTest`, no Lombok. See the `spring-boot-4-conventions` skill.
- Checkstyle and the ArchUnit `ConventionsTest` enforce the mechanical rules; `mvn verify` must be green.
- Angular: standalone components, typed HTTP clients, accessible templates, and tests for every validation rule. See the `angular-developer` skill.
- The app's `eslint.config.mjs` (from `.claude/frontend/`) enforces the mechanical Angular rules; `ng lint` must be green.

## Commits

- Never commit automatically. Ask before every `git commit`; permission is single-use.
