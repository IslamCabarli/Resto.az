# T13 — Verified restaurant reviews · 2026-12-19

Backend source e0a8fd55ab13cfafba8927c70fa091db3ce608c5. T07 already lists public reviews newest-first; T08 supplied the order FK. No new migration, dependency or API shape. The existing POST /api/v1/restaurants/{restaurantId}/reviews now accepts the documented JSON object with order_id, rating and optional nullable text. A paid but not served order is not sufficient.

- Authentication first (401). JSON only, strict positive integer order ID and integer rating 1–5. No author, restaurant, status or date overrides. Absent, other-owner, wrong-venue, inactive, not-served and duplicate orders produce the same localized order_id validation failure (422). Only 201 returns a review; response fields match the five-field public resource. No phone fallback for unnamed users.
- Scope the order to the caller, lock and check OrderPolicy. Lock the active restaurant before inserting, then compute rating to two decimals and count from review rows inside the same transaction. The database also enforces one row per order. A simulated failed aggregate update rolled back the insertion; retry then succeeded.
- Focused read/write + pre-refresh guard suite 84 tests / 650 assertions. Full SQLite in-memory suite 738 / 10263. Initial full Pint detected a test spacing issue after formatting; fixed and reran all gates. Pint 146, strict Composer validation, fresh installed and locked audits, dev-stack, Flutter analyze and 197 tests passed. Static self-review, not independent approval.

## Disposable PostgreSQL and real HTTP

32 requests on two dedicated loopback servers. Created orders against the seeded catalog. A paid fixture progressed via staff status requests through served; separate served fixtures exercised races. No payment simulation is claimed as payment acceptance. Checked unauthenticated, missing and oversized IDs, foreign and cross-venue access, invalid JSON field types, ownership overrides, status eligibility, creation, duplicate and newest-first public results.

Two independent sessions waited concurrently at a held lock in each race. The same order yielded 201/422 and distinct orders at that venue yielded 201/201. Four unique order IDs, four public reviews and rating 3.50 (4, 5, 2, 3), with the other venue empty. Owned servers, probe and database removed. Both env files unchanged. Ordinary LOCAL server checked with anonymous POST only (401); no primary review writes.
