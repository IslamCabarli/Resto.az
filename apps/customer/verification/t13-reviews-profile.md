# T13 — Profile, order history and reviews · 2026-12-19

Mobile source a7143e092133c4fe7b1ff8ef7165c303388d58ac; [review backend](../../../docs/verification/T13_REVIEWS.md) in #35. No contract, app dependency or backend changes in the mobile PR.

## Checks

- Flutter analyze clean; 211 tests passed, including 60 focused auth, cart, checkout and T13 cases. Two pre-existing discovery sort-option tap warnings remained visible. Verified 174 matching AZ/EN/RU string keys, paginated order history and review controls at 320 logical pixels / 200% text.
- GET /orders uses the authenticated client, scopes pages to the signed-in account and cancels disposed reads. PATCH /me profile requests serialize with session changes. A served snapshot enables review; only order ID, rating and optional trimmed text are sent. UI suppresses double taps and remembers successful reviews for this session only. The server rejects duplicates even after restart. Public list, detail and recent reviews refresh after creation.
- An early logout widget regression surfaced identical generic messages for loyalty and logout. A dedicated localized progress error now identifies the failed read. GET /me/loyalty belongs to T14. The 7/10 state and retry were verified with fixture responses only; no simulated counter appears in the app.
- PHP regression: 738 tests / 10263 assertions, Pint 146, strict Composer validate, fresh installed and locked audits, dev-stack passed. Static self-review only.

## Android + real isolated API

Run integration_test/real_reviews_device_test.dart only on a disposable LOCAL dataset. Use current migrations and seeds, Demo Nar Bağı ID 1, a synthetic LOCAL login matching the integration fixture and its sole served order ID 1 at table 5, one line and no reviews. This is a served-state fixture, not a payment. Use an isolated server on host loopback port 18130 after verifying its database; null logs, array session/cache. Build debug Android x64 with API_BASE_URL=http://10.0.2.2:18130/api/v1 and T13_ISOLATED=true, no discovery override. In-memory token storage only.

An initial fixture lacked the required zero coupon amount; fixed the test setup, not the schema. An initial device check matched typed text before PATCH completed; the final test waits for the updated profile label, confirms the editor closed and checks the signed-in session. The API 36 emulator then passed LOCAL sign-in → update public name → history → served detail → publish five-star comment → open venue. Real public detail and GET reviews matched the new author, score and count, and the new comment was visible. PostgreSQL independently confirmed one matching review for the correct user, order and venue, count 1 and rating 5. RESTO_T13_REVIEWS_PASS and test completion observed.

Debug integration APK SHA-256 4cebf8aa74658f76d821f10909cccd6e3d8aa45ee6da31b97552934f7791363f. Dedicated server and test database removed, env files unchanged, ordinary main APK b6ac5569c143f286db6a7434d176a4f5972e3b9568333f8876fb40deb2610632 restored and resumed. No primary review writes. No physical-device, iOS, live SMS, live payment, visual signoff or production claim.
