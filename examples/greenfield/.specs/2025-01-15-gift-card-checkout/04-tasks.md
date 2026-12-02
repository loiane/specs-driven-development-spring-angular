# Tasks: 2025-01-15-gift-card-checkout

> Owner: `spring-architect` · Phase 3 · Template: `.claude/templates/tasks.template.md`
>
> One task = one vertical slice (independently reviewable and committable). Each task has explicit Test-IDs, files in scope, and gates. Tasks are executed by `/build <task-id>`.

## Inputs

- `03-design.md` revision: rev 2 (2025-01-15)

## Task Index

| ID | Title | AC-IDs | Depends on | Gates |
|---|---|---|---|---|
| T-001 | Apply a gift card at checkout (happy path, end to end) | AC-001, AC-005 | — | format, compile, archunit, unit, slice, it, coverage |
| T-002 | Reject unknown, expired, and depleted cards | AC-002, AC-003, AC-004 | T-001 | format, compile, archunit, unit, slice, it, coverage |
| T-003 | Idempotent retries | AC-006 | T-001 | format, compile, archunit, unit, slice, it, coverage |

## Tasks

### T-001: Apply a gift card at checkout (happy path, end to end)

- **AC-IDs:** AC-001, AC-005
- **Test-IDs:** T-001-T1 (IT — card covers subtotal), T-001-T2 (IT — partial redemption leaves remaining balance), T-001-T3 (unit — hashing is deterministic), T-001-T4 (slice — 200 response shape), T-001-T5 (contract — 200 matches `openapi.yaml`)
- **Files in scope:**
  - `src/main/resources/db/migration/V1__gift_cards.sql`
  - `src/main/resources/openapi/openapi.yaml`
  - `src/main/java/com/example/checkout/giftcard/api/GiftCardController.java`
  - `src/main/java/com/example/checkout/giftcard/api/GiftCardRedemptionService.java`
  - `src/main/java/com/example/checkout/giftcard/api/dto/RedeemRequest.java`
  - `src/main/java/com/example/checkout/giftcard/api/dto/RedeemCommand.java`
  - `src/main/java/com/example/checkout/giftcard/api/dto/GiftCardRedemptionResult.java`
  - `src/main/java/com/example/checkout/giftcard/model/GiftCardEntity.java`
  - `src/main/java/com/example/checkout/giftcard/model/GiftCardRedemptionEntity.java`
  - `src/main/java/com/example/checkout/giftcard/repository/GiftCardRepository.java`
  - `src/main/java/com/example/checkout/giftcard/repository/GiftCardRedemptionRepository.java`
  - `src/main/java/com/example/checkout/giftcard/service/GiftCardCodeHasher.java`
  - `src/main/java/com/example/checkout/giftcard/service/GiftCardRedemptionServiceImpl.java`
  - `src/main/java/com/example/checkout/giftcard/service/GiftCardProperties.java`
  - `src/test/java/com/example/checkout/ArchitectureTests.java`
  - `src/test/java/com/example/checkout/ConventionsTest.java`
  - `src/test/java/com/example/checkout/giftcard/GiftCardRedemptionIT.java`
  - `src/test/java/com/example/checkout/giftcard/api/GiftCardControllerTest.java`
  - `src/test/java/com/example/checkout/giftcard/api/GiftCardContractTest.java`
  - `src/test/java/com/example/checkout/giftcard/service/GiftCardCodeHasherTest.java`
- **Dependencies:** none
- **Gates to run after green:** `format`, `compile`, `archunit`, `unit`, `slice`, `it`, `coverage`
- **Rollback:** revert the commit; `V1__gift_cards.sql` only creates new tables, so drop them if the migration already ran.
- **Notes:** First backend task of the feature, so it adds `ConventionsTest` (see `archunit-rules`) and the `giftcard` boundary rules in `ArchitectureTests`. ITs use Testcontainers Postgres (mandatory per `_stack.json`; H2 is not allowed).

### T-002: Reject unknown, expired, and depleted cards

- **AC-IDs:** AC-002, AC-003, AC-004
- **Test-IDs:** T-002-T1 (unit — unknown code), T-002-T2 (unit — expired card), T-002-T3 (unit — depleted card), T-002-T4 (slice — 422 `ProblemDetail` per code, cart untouched), T-002-T5 (contract — 422 matches `openapi.yaml`)
- **Files in scope:**
  - `src/main/resources/openapi/openapi.yaml`
  - `src/main/java/com/example/checkout/giftcard/api/GiftCardController.java`
  - `src/main/java/com/example/checkout/giftcard/api/dto/GiftCardRedemptionResult.java`
  - `src/main/java/com/example/checkout/giftcard/service/GiftCardRedemptionServiceImpl.java`
  - `src/test/java/com/example/checkout/giftcard/service/GiftCardRedemptionServiceImplRejectionTest.java`
  - `src/test/java/com/example/checkout/giftcard/api/GiftCardControllerTest.java`
  - `src/test/java/com/example/checkout/giftcard/api/GiftCardContractTest.java`
- **Dependencies:** T-001
- **Gates to run after green:** `format`, `compile`, `archunit`, `unit`, `slice`, `it`, `coverage`
- **Rollback:** revert the commit; no schema change.

### T-003: Idempotent retries

- **AC-IDs:** AC-006
- **Test-IDs:** T-003-T1 (IT — same key twice applies once and returns the same `redemptionId`), T-003-T2 (IT — same key, different order → 409), T-003-T3 (slice — missing `Idempotency-Key` → 400)
- **Files in scope:**
  - `src/main/resources/openapi/openapi.yaml`
  - `src/main/java/com/example/checkout/giftcard/api/GiftCardController.java`
  - `src/main/java/com/example/checkout/giftcard/service/GiftCardRedemptionServiceImpl.java`
  - `src/main/java/com/example/checkout/giftcard/service/IdempotencyStore.java`
  - `src/test/java/com/example/checkout/giftcard/IdempotentRedeemIT.java`
  - `src/test/java/com/example/checkout/giftcard/api/GiftCardControllerTest.java`
- **Dependencies:** T-001
- **Gates to run after green:** `format`, `compile`, `archunit`, `unit`, `slice`, `it`, `coverage`
- **Rollback:** revert the commit; relies on the `unique (gift_card_id, idempotency_key)` constraint already created by T-001.

## Cross-cutting items (handled in Phase 5)

- Mutation testing on `com.example.checkout.giftcard..`
- Contract test wiring (swagger-request-validator) is shared by T-001 and T-002

## Open Questions

*(none)*

## Resolved Questions

- Q-001: Should the walking skeleton ship the controller in T-001, or keep the service internal until rejection paths exist?
  - Proposed default: ship the controller in T-001
  - Rationale: each task must be a reviewable vertical slice; an unreachable service cannot be integration-tested over HTTP.
  - Status: resolved 2025-01-15 — accepted proposed default.

## Sign-off

- [x] Every AC from `01-spec.md` is covered by at least one task.
- [x] Every task has Test-IDs and Files-in-scope.
- [x] All `Q-NNN` resolved or deferred-with-rationale.
- [x] Reviewed by user on 2025-01-15.
