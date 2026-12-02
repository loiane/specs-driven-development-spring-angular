# Test plan: gift-card-checkout

> Owner: `spring-implementer` · Phase 5

## Coverage matrix

| AC      | Unit                                                   | Slice (`@WebMvcTest`)                | Integration (Testcontainers)                | Contract (OpenAPI)          |
|---------|--------------------------------------------------------|--------------------------------------|---------------------------------------------|-----------------------------|
| AC-001  | —                                                      | `returnsAppliedBody`                 | `GiftCardRedemptionIT.appliesCardThatCoversSubtotal` | 200 response schema |
| AC-002  | `rejectsUnknownCode`                                   | `returns422ForEachRejection` (`unknown`)  | —                                      | 422 error envelope          |
| AC-003  | `rejectsExpiredCard`                                   | `returns422ForEachRejection` (`expired`)  | —                                      | 422 error envelope          |
| AC-004  | `rejectsDepletedCard`                                  | `returns422ForEachRejection` (`depleted`) | —                                      | 422 error envelope          |
| AC-005  | —                                                      | —                                    | `GiftCardRedemptionIT.partialRedemptionLeavesRemainingBalance` | (covered transitively) |
| AC-006  | —                                                      | `rejectsMissingIdempotencyKey`       | `IdempotentRedeemIT.sameKeyTwiceAppliesOnce`, `IdempotentRedeemIT.sameKeyDifferentOrderConflicts` | header in spec |

## Test types in use

- **Unit**: plain JUnit 5 with stub repositories; no Spring context.
- **Slice**: `@WebMvcTest(GiftCardController.class)` with a `@MockitoBean` service.
- **Integration**: `@SpringBootTest(webEnvironment = RANDOM_PORT)` + Testcontainers 2.x Postgres (`org.testcontainers.postgresql.PostgreSQLContainer`, `@ServiceConnection`); Flyway applies migrations on start.
- **Contract**: swagger-request-validator wired into MockMvc fails any divergence between the live response and `openapi.yaml`.
- **Architecture**: `ArchitectureTests` (feature boundaries, no cycles) and `ConventionsTest` (`@Validated` controllers, `@Valid` bodies, no `Pageable` parameters, `@DisplayName` on every test).

## Representative tests

```java
@SpringBootTest(webEnvironment = RANDOM_PORT)
@AutoConfigureRestTestClient
@Testcontainers
class GiftCardRedemptionIT {

    private static final String REDEEM_PATH = "/orders/{orderId}/gift-card";

    @Container @ServiceConnection
    static PostgreSQLContainer postgres = new PostgreSQLContainer("postgres:17-alpine");

    @Autowired RestTestClient client;
    @Autowired GiftCardFixtures cards;

    @Test
    @Tag("AC-001")
    @DisplayName("AC-001: given a card that covers the subtotal, when redeemed, then the subtotal is fully debited")
    void appliesCardThatCoversSubtotal() {
        var card = cards.issued(10_000);
        client.post().uri(REDEEM_PATH, UUID.randomUUID())
            .header("Idempotency-Key", "key-0000000000001")
            .body(new RedeemRequest(card.code(), Money.usd(2_500)))
            .exchange()
            .expectStatus().isOk()
            .expectBody().jsonPath("$.remainingBalance.amount").isEqualTo(7_500);
    }
}
```

```java
@WebMvcTest(GiftCardController.class)
class GiftCardControllerTest {

    @Autowired MockMvc mvc;
    @MockitoBean GiftCardRedemptionService service;

    @ParameterizedTest
    @ValueSource(strings = {"gift_card.unknown", "gift_card.expired", "gift_card.depleted"})
    @Tag("AC-002") @Tag("AC-003") @Tag("AC-004")
    @DisplayName("AC-002..004: given a rejected card, when redeemed, then 422 ProblemDetail carries the code")
    void returns422ForEachRejection(String code) throws Exception {
        when(service.redeem(any())).thenReturn(new GiftCardRedemptionResult.Rejected(code));
        mvc.perform(post("/orders/{orderId}/gift-card", UUID.randomUUID())
                .header("Idempotency-Key", "key-0000000000001")
                .contentType(APPLICATION_JSON)
                .content("""{"cardCode":"ABCD1234EFGH5678","orderSubtotal":{"amount":2500,"currency":"USD"}}"""))
           .andExpect(status().is(422))
           .andExpect(jsonPath("$.code").value(code));
    }
}
```

## Mutation testing

PIT runs under `mvn -Ppit`, scoped to `com.example.checkout.giftcard..`. Survivors in changed packages are killed or justified in `07-validation-report.md`.

## Gap-NNN entries

*(empty — `/test` after T-003 found no gaps; new-code coverage is 100% on this feature's lines.)*

## What is intentionally NOT tested

- The shared `ProblemDetail` handler (covered by the platform's existing tests).
- Spring Security configuration (covered by the always-on `SecurityConfigurationTest` in `shared`).
