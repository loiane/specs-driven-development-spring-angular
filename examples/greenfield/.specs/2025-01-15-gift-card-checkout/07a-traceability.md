# Traceability: 2025-01-15-gift-card-checkout

Generated: 2025-01-22T14:31:09Z

| AC      | Title                     | Tests | Production code |
|---------|---------------------------|-------|-----------------|
| AC-001  | Apply a valid gift card   | `giftcard.GiftCardRedemptionIT`, `giftcard.api.GiftCardControllerTest`, `giftcard.api.GiftCardContractTest` | `giftcard.service.GiftCardRedemptionServiceImpl`, `giftcard.api.GiftCardController` |
| AC-002  | Reject unknown card       | `giftcard.service.GiftCardRedemptionServiceImplRejectionTest`, `giftcard.api.GiftCardControllerTest` | `giftcard.service.GiftCardRedemptionServiceImpl` |
| AC-003  | Reject expired card       | `giftcard.service.GiftCardRedemptionServiceImplRejectionTest`, `giftcard.api.GiftCardControllerTest` | `giftcard.service.GiftCardRedemptionServiceImpl` |
| AC-004  | Reject depleted card      | `giftcard.service.GiftCardRedemptionServiceImplRejectionTest`, `giftcard.api.GiftCardControllerTest` | `giftcard.service.GiftCardRedemptionServiceImpl` |
| AC-005  | Partial redemption        | `giftcard.GiftCardRedemptionIT` | `giftcard.service.GiftCardRedemptionServiceImpl`, `giftcard.model.GiftCardEntity` |
| AC-006  | Idempotent retry          | `giftcard.IdempotentRedeemIT`, `giftcard.api.GiftCardControllerTest` | `giftcard.service.IdempotencyStore` |

## Notes

- Every AC has at least one `@Tag("AC-NNN")` test; every test has a `@DisplayName` (enforced by `ConventionsTest`).
- Production-code column derived heuristically from test imports; verified manually during `/review`.
