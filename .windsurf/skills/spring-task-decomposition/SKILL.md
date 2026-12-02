---
name: spring-task-decomposition
description: Decompose a Spring Boot 4 design into vertical-slice TDD-shaped tasks with stable IDs, AC traceability, files-in-scope, and per-task gates. Use when authoring `04-tasks.md`.
when_to_use:
  - Phase 3 (Plan) — turning `03-design.md` + `01-spec.md` into an ordered task list.
  - Re-planning after a spec change.
authoritative_references:
  - .windsurf/templates/tasks.template.md
  - .windsurf/checklists/implementation-dod.md
---

# Spring task decomposition

## Sizing rule

Each task is **one vertical slice**: a coherent behavior change that a reviewer can read as one diff and that can be committed on its own — typically one endpoint or use case end to end (DTO + validation + service + persistence + its tests).

- **Split** when a slice touches more than one bounded context, needs more than one migration, or its diff would be too large to review in one sitting.
- **Merge** tasks that cannot be tested independently (a DTO with no consumer, a repository with no service) into the slice that first uses them.
- The implementing agent runs one task per `/build` and stops for a commit, so the task boundary is also the review and rollback boundary.

## Shape

A good task has all of:

1. **Stable ID** `T-NNN`. Never renumber.
2. **Linked AC-IDs** — what user-visible criteria this task moves forward.
3. **Test-IDs** — at least one (`T-NNN-T1`, `T-NNN-T2`).
4. **Files in scope** — every path the task is allowed to edit (production + tests). The hook enforces this.
5. **Dependencies** — `T-NNN` IDs that must be `done` first.
6. **Gates** — which harness layers run for this task (default: all that touch the changed packages).
7. **Rollback** — one sentence on how to revert if validation fails.

## Layering convention

Order tasks so that dependencies flow inward:

1. **Walking skeleton** — the first backend task of a feature adds `ConventionsTest` (see `archunit-rules`) if the project doesn't have it yet, plus any shared contract (OpenAPI snippet, migration) the slices need.
2. **Vertical slices** — one task per use case, each with its unit, slice, and integration tests (Testcontainers) in the same task.
3. **Cross-cutting** — architecture rules, error envelope, observability (Phase 5 or a final task).

## Worked example (excerpt from `04-tasks.md`)

```markdown
### T-001 — Apply a gift card to an order (`POST /checkout/{orderId}/gift-card`)
- **AC-IDs:** AC-001, AC-002, AC-003
- **Test-IDs:** T-001-T1 (slice — rejects blank code), T-001-T2 (slice — 404 when order missing), T-001-T3 (IT — balance deducted and persisted)
- **Files in scope:**
  - `src/main/java/com/example/shop/checkout/api/dto/ApplyGiftCardRequest.java`
  - `src/main/java/com/example/shop/checkout/api/GiftCardController.java`
  - `src/main/java/com/example/shop/checkout/service/GiftCardService.java`
  - `src/test/java/com/example/shop/checkout/api/GiftCardControllerTest.java`
  - `src/test/java/com/example/shop/checkout/GiftCardCheckoutIT.java`
- **Dependencies:** none
- **Gates:** format, compile, archunit, unit, slice, it, coverage
- **Rollback:** revert the commit; no schema change.

### T-002 — Show remaining gift-card balance (`GET /gift-cards/{code}`)
- **AC-IDs:** AC-004
- **Test-IDs:** T-002-T1 (slice — 404 for unknown code), T-002-T2 (IT — returns balance)
- **Files in scope:** controller method + service method + their tests (concrete paths)
- **Dependencies:** T-001
- **Gates:** format, compile, archunit, unit, slice, it, coverage
```

## Anti-patterns

- "Implement gift cards" — an epic, not a slice.
- Layer-by-layer tasks ("add DTO", then "add controller", then "add service") — none is testable or reviewable on its own.
- A task with no `Test-IDs` — TDD impossible.
- A task whose `Files in scope` is `**/*` — hook will block edits.
- Two tasks editing the same file in parallel — serialize them.
- A task that says "refactor X" without an AC — refactors happen inside the refactor phase of `/build`, not as a standalone task.

## Self-check

- [ ] Every AC from `01-spec.md` is reachable from at least one task's `AC-IDs`.
- [ ] Every task has ≥1 `Test-ID`.
- [ ] Every task is one vertical slice, independently testable and committable.
- [ ] `Files in scope` is concrete paths, not glob patterns.
- [ ] Dependency DAG has no cycles.
