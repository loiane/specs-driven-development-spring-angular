---
trigger: glob
globs: ["**/src/test/**/*.java"]
description: "Test code rule — JUnit 5, Testcontainers, traceability tagging."
---
<!-- GENERATED from .windsurf/rules/test-code.md by tools/generate-platforms.sh. Do not edit; edit the source and regenerate. -->

# Test code rule

Apply `.claude/skills/junit5-testcontainers-patterns/SKILL.md` and `.claude/skills/requirements-traceability/SKILL.md`.

## Required

- Tests asserting an AC have BOTH `@Tag("AC-NNN")` and `@DisplayName("AC-NNN: …")`.
- Smallest scope wins: plain JUnit ≺ slice ≺ `@SpringBootTest`.
- Testcontainers IT (with `@ServiceConnection`) is mandatory when the project declares Testcontainers and the change touches a repo / DB-touching controller / migration / message broker.
- Image tags pinned (`postgres:17-alpine`).

## Forbidden

- `@Disabled` without `# DisabledReason: <link>` on the prior line.
- Removing assertions to make a test pass.
- `Thread.sleep` for sync (use Awaitility).
- Hard-coded host ports.
- Mocking the SUT.
- `@MockBean` (removed in Spring Boot 4; use `@MockitoBean`).
