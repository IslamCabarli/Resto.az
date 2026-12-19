# T19 — kitchen tablet verification · 2026-12-19

## Acceptance

Two concurrent read-only API 36 Android emulators, one configured as a 1600 × 1000 landscape tablet (density 200), ran separate debug APKs with in-memory test storage. A disposable seeded PostGIS database, dedicated Redis prefix and queue, real worker, Reverb and LOCAL API served both. No primary records were used. The kitchen account was created only in the disposable database with a matching venue and kitchen membership.

1. Kitchen signed in through the OTP UI. Three empty lanes, live subscription indicator, landscape and native wake-lock state were asserted before checkout.
2. The customer app used the real menu, checkout and sandbox flow, including a lost session response and idempotent retry. The tablet rendered the highlighted order card and notification banner, matching table 5 and the fixture note. A delegating observer on the real feed also required a paid WebSocket event for this order. REST reconciliation stayed enabled, so this is not a claim about which transport won a race.
3. Only after the customer screen showed **Ödənildi** did the tablet tap **Qəbul et**. The real PATCH advanced the ticket. The kitchen showed its next action, and the customer detail poll changed the visible label to **Qəbul edildi**. Both integration tests completed successfully.
4. Independent SQL verified one accepted order, one successful sandbox payment, one payout, no failed jobs. Two units at 1001 qəpik, 2502 − 500 − 0 = **2002 qəpik**. No real bank transaction.

**Timing:** A test-only PostgreSQL trigger recorded clock_timestamp() just before the created → paid update. The tablet sent a bodyless marker over loopback after the Flutter test found the rendered card and banner. Host/DB clock offsets were bracketed with SQL round trips before and after the flow. Final observed interval **925–1178 ms**, below 3000 ms even at the upper estimate. Includes transaction completion, dispatch, UI observation and marker delivery, not checkout time or end-to-end provider latency. This is a LOCAL sample, not a production percentile. An earlier iteration measured 643–881 ms before adding explicit paid-frame observation and clearing cached tickets on background.

## Local reproduction boundary

Use an isolated environment only. See [app configuration](../README.md) and [realtime](../../../docs/api/realtime.md). Run integration_test/real_kitchen_device_test.dart and the customer integration_test/real_payment_device_test.dart with T19_ISOLATED=true, API_BASE_URL=http://10.0.2.2:18160/api/v1 and the customer's T16_ISOLATED=true. For the tablet, point REVERB_URL at ws://10.0.2.2:18191 and supply the matching public key and LOCAL origin. Use the seeded first restaurant and table ID 5 with an otherwise empty order store. Provision the LOCAL fixture staff identity specified in the test without altering existing users.

The external harness must listen on loopback port 18192 for bodyless POST /ready (start customer), /displayed (timestamp) and /wait-customer (release on RESTO_T16_PAYMENT_PASS after paid status), responding 204. Require both T19 success markers and both test completions. The coordinator, disposable timing trigger and server-only ephemeral signing secret are not production endpoints or Flutter build inputs. The first harness attempt failed before launch due to SQL quoting; that database was removed and the harness corrected. Verified cleanup: isolated server stopped, queue drained, database removed, both env files unchanged, temporary tablet stopped and regular customer main resumed.

APK SHA-256:

* Tablet test: 5221f3523a415ce2c5f86c90ca257415eb566143a160d12ebc0b078a995511fb
* Customer test: 51fa4362ec4411f951bb3b57da946aeaaf486461d418e033c71b3ba120abef45
* Restored customer main: eac05a06f950b6a22dfbad9e490126971b80eeafc4d84c1ec160b805325f0388

## Other verification and limits

* Enforced offline locks, generation for both apps and clean analysis. Customer 229, core 4 and kitchen 18 tests. Kitchen includes scope/response validation, stale delivery, terminal removal, duplicate taps, polling fallback, 401/403, logout, cancellation, resume, 640 × 360 and AZ/EN/RU at 200%. ARB parity: 36 strings; parsed native manifests and plist. The Flutter CI job now checks all three projects, not live emulators.
* Backend 784 tests / 10852 assertions, Pint 172 files, strict Composer validation, fresh installed and locked audits and real dev-stack probe. No contract, schema or backend changes.
* Static self-review and automated Android tests only. Emulators used no audio: Android tone code compiled, but audible delivery, physical tablet UX, live network failures, iOS and release signing remain unverified. Polling fallback was exercised with a test adapter. Existing connected sockets are not immediately evicted on revocation; authorization is rechecked during REST reconciliation and new subscription.
