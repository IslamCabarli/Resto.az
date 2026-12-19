# T14 — Loyalty and earned coupons · 2026-12-19

Backend source cc83261deb1c5eb16c6b2406e200af077101553f. Existing GET /me/coupons and POST /orders behavior is retained. GET /me/loyalty uses the authenticated profile only, returns four integer fields, no-store, and reports zero without creating a database row. No contract or dependency changes.

## Transaction boundary

- Migration 2026_12_19_000004_create_loyalty_progress.php adds one progress row per participating account and a credit record keyed by order ID to deduplicate paid and reversed events across retries, resets and process restarts. Rollback refuses nonempty loyalty storage. It does not infer payment events from historical orders.
- After authorizing and saving a transition to paid, refunded or cancelled, call **Loyalty::synchronize(order ID) in that same database transaction**. The service locks and re-reads the persisted order. It never trusts a client amount or user ID. A paid order counts when subtotal_minor minus discount_minor is at least 3000, even if the coupon reduces total_minor below that threshold. The per-user progress lock serializes concurrent orders. At ten, issue 500 qəpik once, tied to the tenth order, expiring 90 days later, and reset to zero.
- A counted refund/cancellation decrements the current counter once, with a floor at zero. No clawback or reactivation of existing coupons: the plan specifies counter reversal, not coupon reinstatement. Staff cancellation calls the service already. T15 must integrate the payment/refund transaction; these checks use paid/refunded fixtures, not a provider. Existing expiry checks reject at equality and show effective expired status on read without mutating it.

## Verification

- Focused loyalty, customer, staff and isolation: 151 tests / 1584 assertions. Full backend: 751 / 10411; Pint 150, strict Composer validation, uncached installed and locked audits and dev-stack passed. Flutter analyze / 211 tests green. Historical isolated migration tests now unwind T14 first. Static self-review only.
- Fresh disposable PostgreSQL: migrated the previous 14 migrations, seeded, applied, rolled back and reapplied only T14. Existing snapshots unchanged. 20 HTTP requests including private progress, owner isolation, coupons, real creation/redemption, rejection of reuse and kitchen cancellation. Three two-worker lock tests each observed two waiters: replay of one paid order counted once, the concurrent tenth and eleventh yielded one 500-qəpik coupon and count 1, concurrent refund of one credited order reversed once. Real gross 3000 → customer total 2500 after coupon still counted on the paid fixture. Owned database, servers and probe removed.
- LOCAL: checked target, empty order/coupon storage, pending migration allowlist, and pretend SQL (two tables, one index) before applying the single migration. Existing data snapshots and env files unchanged. Health 200 and anonymous loyalty/coupon reads 401. No primary credits, customers, payments or rewards created by this verification.

The T13 mobile progress widget was tested separately with fixtures. No claim of live payment, iOS execution or a production rollout.
