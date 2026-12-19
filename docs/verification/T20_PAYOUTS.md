# T20 — restaurant payout summary

Read-only CLI for operators with backend access. It reads T15 payout postings, **not** bank settlements. It never changes a status, issues a transfer, calls a provider or replays a payment. The restaurant argument is a positive decimal ID, not a slug. No customer data, payment references or order-level details are printed.

From the repository root, substituting an existing restaurant ID:

~~~sh
docker compose -f infra/docker-compose.yml exec -T php php artisan payouts:summary 1
docker compose -f infra/docker-compose.yml exec -T php php artisan payouts:summary 1 --from=2026-12-01 --to=2026-12-31
~~~

* Omit both dates for all history or supply both, inclusive **Asia/Baku** calendar days. The query uses the existing restaurant/time index with UTC start inclusive and next-day start exclusive on payouts.created_at. A reversal belongs to its posting day, even if the original was in a different month. A later refund does not erase the earlier sale.
* originals includes pending and settled originals. reversals reports offsets in the same convention. net subtracts the second row from the first, including entry counts. Negative net figures are possible. An existing restaurant with no postings returns zeros. Exit 2: invalid arguments; exit 1: unknown venue or unsafe report. No truncated money totals.
* All amounts are integer AZN qəpik. Gross = subtotal after item discounts, before coupon. Sum the **stored** per-payment commissions (floor of gross / 20), not 5% of the period aggregate. Sum of restaurant and commission equals gross. Customer = gross − coupon; platform = commission − coupon. Restaurant + platform = customer. Platform contribution can be negative. A coupon never reduces the restaurant share.
* Example: 3333 gross with 500 coupon → 166 commission, 3167 restaurant, 2833 paid, −334 platform. A full reversal in another period offsets each of these values. The report checks fee arithmetic and aggregate bounds; it does not reconcile external provider records or certify ledger completeness.

## Verification · 2026-12-19

* PaymentTest: 23 tests / 319 assertions in the focused run. Isolated SQLite: 1, 3000 and 3333 qəpik, partial and full coupons, pending and settled originals, refund replay, leap days, invalid ranges, empty and foreign venue, boundary instants, invalid stored fee, and no writes. Two payments of 3333 and 7 have combined fee 166, not 167.
* Disposable PostgreSQL/PostGIS: 29 actual HTTP requests to two dedicated LOCAL processes, 5 Redis jobs. Two workers observed waiting in each race (session, success, refund). Two paid orders, one refund, only two original rows plus one reversal. One order charged 2833 after a 500 coupon. No failed jobs. No raw payment payload persisted.
* Eleven actual CLI invocations checked all-time and Baku date boundaries including microseconds, empty/foreign results, invalid arguments, and a synthetic bigint limit fixture. The exact PHP_INT_MAX posting remained readable; a sum above the limit failed without partial totals. Before the synthetic overflow fixture, payment, payout, coupon and order digests were unchanged by reporting.
* First external wrapper hit a 245-second timeout; its unique leftover probe and database were identified and removed. Full retry on a fresh isolated target passed. Dedicated processes, database and probe removed, env files unchanged. No primary ledger writes or migrations.
* Full local gates: 787 tests / 10924 assertions, Pint 174 files, strict Composer validation, fresh installed and locked audits, real dev stack. Flutter enforced locks and analysis clean; 229 customer, 18 kitchen and 4 shared tests. No API, schema, dependency or client changes. Static self-review only. An independent review remains required before real money.
