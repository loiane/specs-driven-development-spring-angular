# Implementation Log: 2025-01-15-gift-card-checkout

> Owner: `spring-implementer` · Phase 4 · Append-only

One block per phase transition. On Claude Code the `log-tdd-state-transition` hook appends the block from `.tdd-state.json`; on other platforms the agent writes it in the same format. Agents add a `Notes:` line only when there is a decision worth recording.

---

## Entries

### T-001 · red · 2025-01-16T09:12:40Z

- red_test_signature: `com.example.checkout.giftcard.GiftCardRedemptionIT#appliesCardThatCoversSubtotal`
- last_command: `./mvnw -q verify -Dit.test=GiftCardRedemptionIT -Dtest=none -Dsurefire.failIfNoSpecifiedTests=false`
- last_result: `1 test, 1 failure (expected)`
- red_failure_excerpt:

```text
[ERROR] GiftCardRedemptionIT.appliesCardThatCoversSubtotal:58
java.lang.AssertionError: Status expected:<200 OK> but was:<404 NOT_FOUND>
```

- Notes: the IT drives the endpoint over HTTP with `RestTestClient`, so it compiles before any production class exists and fails on behavior, not on a missing symbol.

### T-001 · green · 2025-01-16T11:47:05Z

- last_command: `./mvnw -q verify`
- last_result: `9 tests, 0 failures`
- Notes: added the Flyway script verbatim from `03-design.md`, entities, repositories, `GiftCardCodeHasher`, `GiftCardRedemptionServiceImpl`, and `GiftCardController`. T-001-T2 (partial redemption, AC-005) passed without further code because the debit is `min(remainingBalance, subtotal)`. `ConventionsTest` was added in this task and passed first time.

### T-001 · refactor · 2025-01-16T12:10:31Z

- last_command: `./mvnw -q verify`
- last_result: `9 tests, 0 failures`
- Notes: moved the hashing salt into a validated `GiftCardProperties` record (`checkout.giftcard.salt`, injected from `CHECKOUT_GIFTCARD_SALT`); moved `min(remainingBalance, subtotal)` into `GiftCardEntity.amountToDebit(...)`.

### T-001 · simplify · 2025-01-16T12:24:02Z

- last_command: `./mvnw -q verify`
- last_result: `9 tests, 0 failures`
- Notes: replaced a `Stream.of(card).filter(...).findFirst().map(...)` chain with straight-line code; renamed `GiftCardEntity.bal` → `remainingBalance`.

### T-001 · done · 2025-01-16T12:25:40Z

- last_command: `./mvnw -q verify`
- last_result: `9 tests, 0 failures`

### T-002 · red · 2025-01-17T09:03:18Z

- red_test_signature: `com.example.checkout.giftcard.service.GiftCardRedemptionServiceImplRejectionTest#rejectsUnknownCode`
- last_command: `./mvnw -q test -Dtest=GiftCardRedemptionServiceImplRejectionTest`
- last_result: `3 tests, 3 failures (expected)`
- red_failure_excerpt:

```text
[ERROR] GiftCardRedemptionServiceImplRejectionTest.rejectsUnknownCode:41
org.opentest4j.AssertionFailedError: expected: Rejected[errorCode=gift_card.unknown]
 but threw: java.util.NoSuchElementException: No value present
```

### T-002 · green · 2025-01-17T10:21:52Z

- last_command: `./mvnw -q verify`
- last_result: `17 tests, 0 failures`
- Notes: every rejection path now returns `Rejected(code)`; the controller maps `Rejected` to a 422 `ProblemDetail` through the shared handler.

### T-002 · refactor · 2025-01-17T10:40:09Z

- last_command: `./mvnw -q verify`
- last_result: `17 tests, 0 failures`
- Notes: collapsed the three guard clauses into `Optional<String> reasonToReject(GiftCardEntity card, Instant now)`.

### T-002 · simplify · 2025-01-17T10:52:44Z

- last_command: `./mvnw -q verify`
- last_result: `17 tests, 0 failures`
- Notes: removed an experimental `RejectionReason` enum — the strings are the API contract and the enum had no behavior. Codes live as constants on `GiftCardRedemptionResult`.

### T-002 · done · 2025-01-17T10:53:30Z

- last_command: `./mvnw -q verify`
- last_result: `17 tests, 0 failures`

### T-003 · red · 2025-01-17T13:30:11Z

- red_test_signature: `com.example.checkout.giftcard.IdempotentRedeemIT#sameKeyTwiceAppliesOnce`
- last_command: `./mvnw -q verify -Dit.test=IdempotentRedeemIT -Dtest=none -Dsurefire.failIfNoSpecifiedTests=false`
- last_result: `1 test, 1 failure (expected)`
- red_failure_excerpt:

```text
[ERROR] IdempotentRedeemIT.sameKeyTwiceAppliesOnce:64
org.opentest4j.AssertionFailedError: expected: <7500> but was: <5000>
```

### T-003 · green · 2025-01-17T14:42:36Z

- last_command: `./mvnw -q verify`
- last_result: `20 tests, 0 failures`
- Notes: `IdempotencyStore` relies on the `unique (gift_card_id, idempotency_key)` constraint; on conflict it loads the existing redemption and returns the same `Applied` result, including the same `redemptionId`.

### T-003 · refactor · 2025-01-17T14:55:18Z

- last_command: `./mvnw -q verify`
- last_result: `20 tests, 0 failures`

### T-003 · simplify · 2025-01-17T15:02:47Z

- last_command: `./mvnw -q verify`
- last_result: `20 tests, 0 failures`
- Notes: made the `Optional<String>` parameter on the response builder required — every caller already passed a value.

### T-003 · done · 2025-01-17T15:03:20Z

- last_command: `./mvnw -q verify`
- last_result: `20 tests, 0 failures`
