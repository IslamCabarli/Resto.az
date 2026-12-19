# T12 — Checkout and order status · 2026-12-19

Flutter source: 255b5e03fcfd17b4b92985488af81d7409970ad1. Backend: #33 on top of T08 orders.

## Automated acceptance

- Flutter analyze clean; 197 tests passed, including 46 focused checkout, repository, auth and cart cases. AZ/EN/RU keys match (153 each); checkout and receipt tested at 320 logical pixels and 200% text scale.
- Tested private headers and allowlisted payload, OTP return, missing table, duplicate submission, expiry and capped coupon, server repricing, malformed or mismatched receipts, 422/429 and uncertain outcomes. A simulated 13.10 AZN estimate became an 11.00 AZN server total. No automatic POST retry. A new user cannot reuse the previous user's receipt.
- Status reads run on five-second ticks, without overlapping requests; verified lifecycle pause/resume, transient errors, 401/404, cancellation and terminal stop. The app shows the last confirmed update during transient failures.
- Backend regression: 707 tests / 9931 assertions, Pint 143, strict Composer validation, fresh installed and locked security audits and dev-stack verification passed. No dependency, API, infrastructure or schema changes in this mobile PR. Static self-review, not independent approval.

## Real Android and PostgreSQL

Use only an empty disposable LOCAL PostgreSQL database with current migrations and demo seeder. Confirm Demo Nar Bağı table 5 has ID 5, and no orders or coupons exist. Verify the dedicated server actually points to that database before exposing it at host loopback port 18120. Use array cache/session, sync queue and null logging. Never point this writing test at the ordinary dev DB.

From apps/customer, build the debug x64 Android target integration_test/real_checkout_device_test.dart with API_BASE_URL=http://10.0.2.2:18120/api/v1 and T12_DEMO_TABLE_ID=5 as Dart defines, no discovery override. Install on the disposable API 36 AVD, launch and require RESTO_T12_CHECKOUT_PASS plus test completion. Remove the owned server/database and restore the normal debug build without defines.

- Resto_API_36, x86_64. The fixture supplies only the resolved table context (camera covered in T10), uses in-memory token storage and real HTTP for discovery, menu, LOCAL sign-in, coupons, creation, successful detail poll and history. No live SMS. The test checked an empty coupon selector, two units and a note, exactly one POST, cleared cart, matching route, a single history record and the rendered total. Coupon redemption is covered separately by backend PostgreSQL checks and mobile widget tests.
- Database verified one created order, table 5, quantity 2 × 1001 qəpik, subtotal 2502, discount 500, coupon 0, total 2002. Dedicated server stopped, owned database dropped, both env files unchanged. No primary order writes.
- Test APK SHA-256: 4e800e1597fa2ac1bc1e6ccb1845d8c2f251bc537f3311c3d62948cc49af2ff5. Normal main APK resumed: d5f0d4e20079074f59536511bbee570931fef2138d0d1b24a95167bee1c6a29f.

No payment, loyalty accrual, physical-device, iOS, manual design or production signoff. The server has no create-order idempotency guarantee.
