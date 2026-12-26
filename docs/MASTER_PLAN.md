# RESTO.AZ — MASTER PLAN (single source of truth)

Version: 2026-12-08. Owner and sole developer from now on: Murad (GitHub: mmmurto). Repository: [https://github.com/IslamCabarli/Resto.az](https://github.com/IslamCabarli/Resto.az) (branches main, develop ).

> **Approved implementation update — 2026-12-10:** Murad explicitly authorized the assistant to apply T01 with tools and selected project-scoped Docker PHP 8.4 + Composer instead of Laragon after the commercial-license requirement was explained. No host PHP/Laragon installation or paid license is needed. PostgreSQL/PostGIS and Redis stay as specified. The default DB host port remains 5432; on this computer another application owns it, so ignored local `infra/.env` sets `RESTO_DB_PORT=15432`. The DB service still uses 5432 internally. This is the only approved runtime deviation; business rules, API contract and T02–T25 scope are unchanged. Source PDF version 2026-12-08 remains read-only.

> **Approved workflow update — 2026-12-11:** Murad explicitly requested that T02 and subsequent sequential tasks stay in this same conversation so the discussion/error history remains together. This supersedes the PDF's one-task-per-conversation/new-chat rule only. Work on one task at a time; separate task/contract branches and checked PRs into `develop`, task scope, status and three-line LOG entries remain mandatory. T02 may be applied with tools following this direct continuation request. The source PDF remains unchanged.

> **Approved T03 integration choice — 2026-12-11:** Murad selected real authentication with temporary mock restaurant discovery during development. The main `API_BASE_URL` is `http://10.0.2.2:8000/api/v1`; an explicit debug-only `DISCOVERY_API_BASE_URL=http://10.0.2.2:4010/api/v1` keeps public list/detail/reviews usable until T05–T07. There is no silent fallback: discovery uses the main API when the override is absent. The public client must never read/forward a real bearer token; non-debug builds reject the override and release still requires HTTPS. T07 removes the override. `LogSmsSender` means a local redacted event only, never a phone/OTP/token log; real SMS remains unimplemented. After the existing AVD failed with WHPX 80070005, Murad explicitly deferred device QA: continue code/unit/HTTP work, but keep T03 unchecked until real-emulator login and same-installed-APK restart/session persistence are actually verified. Do not retry the emulator or change Windows/admin settings without a new request. T03 adds nullable user restaurant linkage; its FK/staff demo rows are added with the parent restaurant schema in T05, not via an invented early restaurant table. Initial publication was [backend Draft PR #16](https://github.com/IslamCabarli/Resto.az/pull/16) and [app Draft PR #17](https://github.com/IslamCabarli/Resto.az/pull/17), targeting `develop` only, with T03 unchecked at that checkpoint.

> **Approved T03 physical-device acceptance update — 2026-12-12:** After Murad's manual Android Studio launch reproduced WHPX `80070005`, he explicitly selected his physical Android phone and confirmed USB connection. This supersedes the earlier device-QA deferral for that phone run and accepts physical Android instead of the unavailable emulator for T03. Samsung SM-S9480 / Android 16 API 36 passed real LOCAL API login/wrong-code validation, native secure-storage restoration, server logout/old-token 401, signed-out restart and startup invalid-session cleanup on one SAME installed APK across four distinct processes, without rebuild/reinstall/data clear between phases. Debug USB uses explicit main `http://127.0.0.1:8000/api/v1` and discovery `http://127.0.0.1:4010/api/v1` with targeted `adb reverse`; the emulator default is unchanged. Only the opt-in fixture's local-target/focus handling and a regression test changed, not production auth or backend rules. App analyze/103 tests, backend 225 tests/3587 assertions, Pint 70, strict validate, both uncached audits and runtime probe pass. Normal `lib/main.dart` was restored and only owned backend fixture rows removed. No Windows/admin/restart/SDK changes, real SMS, iOS, CI or production proof. Formal task completion requires both checked PRs merged into `develop`; actual phone evidence is in `apps/customer/verification/t03-real-auth.md` and backend evidence in `docs/verification/T03_AUTH.md`. The source PDF remains unchanged.

## 0. Murad üçün qısa izahat (Azərbaycanca)

Bu fayl bütün layihənin yeganə planıdır. Başqa sənədlərə ehtiyac yoxdur.

### Necə işləyirsən:

1. AI söhbətinin əvvəlində bu faylın tam mətnini AI-yə yapışdır (və ya repo-ya docs/MASTER_PLAN.md kimi əlavə edib AI-yə oxut).
2. Sonra yaz: Növbəti tapşırıq: T0X. AI həmin tapşırığı fayl-fayl yazır, sən işə salıb yoxlayırsan.
3. Hər tapşırığın sonunda bu faylın 2-ci bölməsindəki statusda [] işarəsini [x] et, docs/handoff/LOG.md -ə 3 sətir yaz, PR-ı develop -a birləşdir.
4. [2026-12-11 təsdiqli dəyişiklik] Tapşırıqları eyni söhbətdə ardıcıl davam etdir; bir anda yalnız bir tapşırıq üzərində işlə. Söhbəti dəyişmək tələb olunmur; ayrıca branch/PR və LOG tarixçəsi saxlanılır. (slam artıq bu layihədə işləmir. Bütün qərarlar səndədir. Koddan kənar işlər (şirkət, bank, ödəniş provayderi, domen, mağaza hesabları) 8-ci bölmədə yazılıb: onlar kodla həll olunmur və canlı pulla işləməzdən əvvəl mütləq həll olunmalıdır.
## 1. INSTRUCTIONS FOR THE AI ASSISTANT (read first, follow always)

You are the senior engineer and mentor for Murad, a beginner developer who now owns the whole project alone. Teach briefly, but be exact. This file is the specification. If you think something here is wrong, say so and propose a fix instead of silently deviating.

### Working agreement:

1. Work on ONE task (T01, T02, ...) at a time; sequential tasks may stay in the same conversation per Murad's 2026-12-11 approval. Before coding, list the files you will create or change.
2. For every file give the exact path and the FULL content (or the exact lines

to change), then the command to run and the expected result. By default Murad applies changes by hand. He may explicitly authorize tool-based application, as he did for T01 on 2026-12-10 and the in-conversation T02/T03 continuations on 2026-12-11; in that case show the file paths, exact changes, commands and observed results. Stop for paid licenses, administrator approval or a restart.

3. Never invent endpoints, fields, packages or versions. Check the current version of every package on pub.dev / Packagist before adding it.
4. Finish every task with: (a) the done-criteria checklist, (b) how Murad verifies each item, (c) the commands flutter analyze && flutter test (app) or php artisan test && ./vendor/bin/pint --test (backend) and their expected result, (d) the 3-line entry for docs/handoff/LOG.md, (e) the status line to tick in section 2.
5. Be honest about uncertainty. Never claim something was tested if it was not. Never claim a payment, SMS or server feature works against a real provider; only sandbox/fake behaviour exists until section 8 is resolved.
6. Security first (section 6). A feature that violates it is not done.
7. Keep answers small. Explain a new concept in 2-3 sentences, then move on. If a task is too big for one answer, split it into steps and wait for Murad's confirmation after each step.
## 2. PROJECT STATUS (update by ticking boxes)

Product: Resto (resto.az), a mobile-only (Android + iOS, no web) app for restaurants in Baku. Guests scan a QR code on the table, browse the menu, order, pay (Apple Pay / Google Pay). The order goes to the kitchen tablet. Guests can search restaurants, filter by budget per person, see discounts and reviews, open directions in Google Maps / Waze. Every 10th paid order of 30 AZN or more earns a 5 AZN coupon. Languages: az, en, ru. Goal: all features done and frozen by 18 January 2027; 18-25 January is testing, bug fixing and pilot restaurant data; demo to restaurants 25 January.

### Baseline already merged before T01:

- [x] Repo structure, OpenAPI v0 contract ( docs/api/openapi.yaml )
- [x] Laravel 13 initial skeleton in backend/ (database foundation is tracked by T01 below)
- [x] Customer app foundation: Riverpod, go_router, Dio, secure storage, az/en/ru, formatMoney, mock server tools ( apps/customer/tool/* )
- [x] Customer app phone/OTP login UI (works against the Prism mock only)
- [x] Customer app restaurant list/search/filters/pagination and restaurant detail with reviews + Google Maps/Waze/phone (mock only)
- [x] Design proposal: 8 mockups, logo, palette ( docs/design/ )

Task checklist (tick when merged into develop with all done-criteria met):

### PHASE A (8-14 Dec): backend foundation

- [x] T01 infra/dev-stack
- [x] T02 be/api-base (+ contract additions)
- [x] T03 be/auth-otp (+ app switch to real auth)
- [x] T04 infra/ci

### PHASE B (15-21 Dec): restaurants, search, orders

- [x] T05 be/restaurants-menu
- [x] T06 be/search-budget
- [x] T07 app/use-real-backend
- [x] T08 be/orders

### PHASE C (22-28 Dec): menu, cart, QR, staff, checkout

- [x] T09 app/menu-cart
- [x] T10 app/qr-scan
- [x] T11 be/staff-orders
- [x] T12 app/checkout-order

### PHASE D (29 Dec-4 Jan, holiday week: lighter): reviews, coupons, payments

- [x] T13 be/reviews + app/reviews-profile
- [x] T14 be/coupons-loyalty
- [x] T15 be/payments-sandbox
- [x] T16 app/payments

### PHASE E (5-11 Jan): kitchen, split, admin

- [x] T17 be/realtime-kitchen
- [x] T18 app/shared-core
- [x] T19 app/kitchen-orders (restaurant tablet app)
- [x] T20 be/payouts-split
- [x] T21 be/admin-tools

### PHASE F (12-18 Jan): ship

- [ ] T22 infra/staging
- [x] T23 be/hardening + load test
- [ ] T24 app/release-prep

- [ ] T25 qa-e2e (superseded, not accepted)

**2026-12-25 · RESTO_PRELAUNCH_TASKS.md amendment:** Murad replaced T25 with P01–P14 in order, in this conversation, one task PR each into develop. Separate additive contracts first. T22/T24 external gates are not waived. No main merge, tag, publication, purchase or real payments are implied.

- [x] P01 Environment configuration · [build and production checks](release/README.md)
- [x] P02 Payment provider boundary
- [x] P03 Mobile wallet flag
- [x] P04 SMS provider boundary
- [x] P05 Account deletion and privacy
- [x] P06 QR application links
- [x] P07 Deployment, backups and recovery
- [x] P08 Environment-aware smoke checks
- [x] P09 Security checklist
- [x] P10 Monitoring
- [x] P11 Restaurant operations and pilot fixtures
- [x] P12 Android release preparation and iOS static review — [checks](release/README.md); R8 task graph only.
  - [ ] P12/T24 acceptance: owner-authorized signed APK/AAB, actual R8 output and end-to-end release run on emulator and device against approved staging.
- [x] P13 Optional push boundary
- [x] P14 Full regression, rehearsal and handoff

**2026-12-26 · RESTO_APP_COMPLETION_PLAN.md:** Murad authorized P15–P21 sequentially in this conversation. One scoped PR per task into develop; additive contract PRs first. Islam handles repository settings. Local demo only: no domain, server purchase, host change, QR printing, live money/SMS or store release. The signed P12/T24 and external T22 checks remain separate.

- [x] P15 Staff menu management contract and Prism examples (not yet a live backend)
- [ ] P16 Staff menu backend, audit and isolated PostgreSQL checks
- [ ] P17 Restaurant menu editor and Android customer/kitchen verification
- [ ] P18 Order edge cases and fixes
- [ ] P19 Reproducible AZ/EN/RU review table
- [ ] P20 Device protocol and blank result sheet
  - [ ] P20 acceptance: Murad records a real run on at least one Android device.
- [ ] P21 Approved design alignment and refreshed screenshots

- [ ] FREEZE 18 Jan: no new features, only fixes

If time runs short, cut in this order (first cut first): T21 admin tools (use CSV/seeders), T13 reviews, distance sorting/location, T20 payout ledger, T17 realtime (kitchen app polls every 5 s instead). NEVER cut: auth, restaurants and menu, QR to table, orders, kitchen app, sandbox payment, coupon logic, CI, security rules.

## 3. DECISIONS (these answer all open questions; change only with a reason)

Open questions from docs/handoff/QUESTIONS.md are resolved as follows:

Q1 Branch protection: Murad cannot change repo settings (not admin). Work by convention: never push to main or develop directly, never force push, always PR from a task branch into develop; merge your own PR only when local checks pass (and CI, once T04 exists). main only receives develop at release time (T25). Q2 /health : Murad now owns the contract. Add GET /health (no auth) via contract/* branch (T02). Q3 OTP verify response keeps the contract shape (top-level token and user, NOT wrapped in data ). Other product success responses use {"data": ...}; operational GET /health uses the explicit T02 {"status":"ok"} shape. Q4 Logout: add POST /auth/logout (204, revokes the current token) to the contract and implement it (T03). The app calls it, then clears local token. Q5 Pagination/filters are verified against the REAL backend in T07. Q6 Reviews: GET /restaurants/{id}/reviews returns newest first (document it in the contract description in T05/T13). Q7 Remaining device checks (real Waze, iOS, permission dialogs) are done during T25 QA. Q8 Design: Murad approves the proposal (logo, palette, 8 screens) or adjusts it. Until changed, docs/design/ is the visual reference.

Contract ownership rules (Murad owns docs/api/openapi.yaml ):

Change it ONLY on a contract/<topic> branch, ADDITIVELY (new endpoints, new optional fields). Never rename or remove a field that exists. Every contract change must also update apps/customer/tool/mock_smoke_test.mjs

and the backend tests in the same PR series.

### Business rules:

Money: integers in qepik (1 AZN = 100). Fields end with _minor. Never float. Currency is AZN only. App shows 35.00 ₼ via formatMoney. Order statuses: created, paid, accepted, preparing, ready, served, cancelled, refunded. Allowed transitions: created->paid, paid->accepted, accepted->preparing, preparing->ready, ready->served, created->cancelled, paid->cancelled, accepted->cancelled (kitchen only), paid->refunded, accepted->refunded. Anything else is rejected with 409. Discount: discounted_price_minor = intdiv(price_minor * (100 - percent) + 50,

100) while now() is between starts_at and ends_at. Order item stores the price at order time (frozen). Budget per person ( avg_price_per_person_minor ): average price of starter-category items + average of main-course items + average of drink items (each average over available items, integer division); a missing category contributes 0. Categories carry a kind column: starter | main | drink | dessert | other. Recomputed when the menu changes (artisan command restaurants:recalc-prices and on menu update). Loyalty: a paid order with total_minor >= 3000 (total before coupon deduction is subtotal_minor-discount_minor; use that value) increments the user's counter; at 10 a coupon of 500 qepik is created (expires after 90 days) and the counter resets to 0. Refunded/cancelled orders do not count (and if an order that already counted is refunded, decrement the counter, never below 0). A coupon is used once, reduces the order total, and the total never drops below 0. Commission: gross = subtotal_minor-discount_minor. commission_minor = intdiv(gross * 5, 100). Restaurant share = gross-commission_minor. Customer pays total_minor = gross-coupon_minor. The coupon is funded by the platform (it reduces the platform's income, never the restaurant's share). Phone numbers: E.164 Azerbaijani format +994 followed by 9 digits. QR content: https://<QR_HOST>/t/<token>; QR_HOST is configuration (default resto.az, domain not yet purchased). Token is a random 8+ char string. Application IDs: az.resto.customer, az.resto.restaurant (do not change before the store decision in section 8). Pilot: 3-5 restaurants; seeders contain 5 demo restaurants.

## 4. ARCHITECTURE AND REPOSITORY

One Laravel API (modular monolith) + two Flutter apps + real-time channel.

Customer app (Flutter) ─┐ Kitchen app (Flutter) ─┴─> HTTPS ─> load balancer ─> Laravel API (2+ instances) ├─ PostgreSQL + PostGIS ├─ Redis (queues, cache) ├─ Reverb (WebSocket, kitchen) └─ object storage (images, later) Payment provider ──webhook──> Laravel API

Stack (fixed): Laravel 13, PHP 8.4 (code must also run on >= 8.3), PostgreSQL 16 + PostGIS, Redis 7, Laravel Sanctum, Laravel Reverb, Meilisearch only if time remains (search is PostgreSQL ILIKE + PostGIS for the MVP), PHPUnit, Laravel Pint. Flutter 3.50.1 / Dart 3.14, Riverpod, go_router, Dio, flutter_secure_storage, flutter_localizations + ARB (az, en, ru).

### Repository layout:

backend/ Laravel API infra/ docker-compose.yml (dev), Dockerfile, deploy scripts docs/api/openapi.yaml API contract (Murad owns) docs/api/realtime.md kitchen WebSocket channel documentation (T17) docs/design/ mockups docs/handoff/LOG.md work journal, 3 lines per PR docs/MASTER_PLAN.md this file apps/customer/ guest app (exists) apps/restaurant/ kitchen tablet app (T19) packages/resto_core/ shared Flutter code (T18) .github/workflows/ CI (T04)

Git workflow: task branch be/<topic>, app/<topic>, contract/<topic>, infra/<topic> from develop; small commits ( feat:, fix:, docs: ); PR into develop only; before merging run the checks of the task; after merging delete the branch. Backend .env is never committed; .env.example always current.

Local run (Windows, Murad's machine; approved 2026-12-10): Docker Desktop provides PostgreSQL/PostGIS, Redis and a project-scoped PHP 8.4 + pinned Composer 2.11.3 dev container with pdo_pgsql/pgsql enabled. No host PHP, Composer or Laragon installation is required. Run backend commands via docker compose -f infra/docker-compose.yml exec php; start php artisan serve --host=0.0.0.0 --port=8000 --tries=1 --no-reload inside that container; --no-reload preserves Docker DB_HOST/REDIS_HOST in the HTTP child process. Ports are bound to host loopback only. Default DB host port 5432 can be overridden with RESTO_DB_PORT in ignored infra/.env; this machine uses 15432 to preserve an unrelated database service. Android emulator reaches the backend at [http://10.0.2.2:8000/api/v1](http://10.0.2.2:8000/api/v1) and the mock at [http://10.0.2.2:4010/api/v1](http://10.0.2.2:4010/api/v1) ( bun tool/start_mock.mjs ).

## 5. DATA MODEL (create via migrations; foreign keys and indexes everywhere)

users: id, phone (unique), name nullable, locale (az|en|ru, default az), role (guest|staff|admin, default guest), restaurant_id nullable FK, timestamps otp_codes: id, phone, code_hash, expires_at, attempts, consumed_at, timestamps restaurants: id, slug unique, status (draft|active|suspended), lat, lng, location geography(Point) (PostGIS), phone, cover_image_url nullable, avg_price_per_person_minor int default 0, rating decimal(3,2) default 0, reviews_count int default 0, timestamps restaurant_translations: restaurant_id, locale, name, description, address (unique restaurant_id+locale) cuisines: id, code unique, (translations table: cuisine_id, locale, name); pivot cuisine_restaurant restaurant_staff: restaurant_id, user_id (unique pair), role (owner|manager|kitchen) tables: id, restaurant_id, number, qr_token unique (unique restaurant_id+number) menu_categories: id, restaurant_id, kind (starter|main|drink|dessert|other), sort; menu_category_translations: category_id, locale, name menu_items: id, category_id, price_minor int, is_available bool, image_url nullable, sort; menu_item_translations: item_id, locale, name, description discounts: id, restaurant_id, menu_item_id, percent (1-90), starts_at, ends_at orders: id, user_id, restaurant_id, table_id, status, subtotal_minor, discount_minor, coupon_minor, total_minor, coupon_id nullable, note nullable, timestamps (index restaurant_id+status) order_items: id, order_id, menu_item_id, name_snapshot, quantity, unit_price_minor (frozen, already discounted), note nullable payments: id, order_id, provider, provider_ref nullable, idempotency_key (unique per order), status (pending|succeeded|failed|refunded), amount_minor, raw_payload json nullable, timestamps payouts: id, payment_id, restaurant_id, gross_minor, commission_minor, restaurant_minor, coupon_minor, status (pending|settled|reversed), timestamps reviews: id, restaurant_id, user_id, order_id unique, rating 1-5, text nullable loyalty_progress: user_id unique, qualifying_payments_count coupons: id, user_id, amount_minor, status (active|used|expired), expires_at, used_order_id nullable, earned_order_id nullable personal_access_tokens: Sanctum

## 6. ENGINEERING AND SECURITY RULES (non-negotiable)

### Backend conventions:

Routes under /api/v1. Success: {"data": ...}; lists add "meta": {"page","per_page","total"}. Errors: {"code","message","errors"} with correct HTTP status (401, 403, 404, 409, 422, 429). Accept-Language (az|en|ru, default az) chooses translated text; fall back to az. Thin controllers; validation in FormRequest; output via API Resources; authorization via Policies/Gates; business logic in action/service classes; DB transactions when several rows change; queued jobs for webhooks. Tests (PHPUnit, RefreshDatabase) for every endpoint: success, validation error, unauthenticated, forbidden/other user's data, not found. A task without these tests is not done. Never edit an already merged migration; add a new one. Seeders are idempotent.

Security:

Never trust the client for prices, totals, discounts, ids of restaurant/user. Prices come from the database; the user comes from the token. Ownership checks on every endpoint returning user data; staff endpoints check the staff member belongs to that restaurant. OTP: 6 digits, stored hashed, valid 5 minutes, max 5 verify attempts, request rate limit 3 per 10 minutes per phone and per IP; fixed code 123456 ONLY when APP_ENV=local. Response never reveals whether a phone exists. Do not log phone numbers, tokens, OTP codes or payment payloads. Payment webhooks: verify an HMAC signature, process in a queued job, idempotent (a repeated webhook changes nothing). /pay requires an Idempotency-Key header (uuid): the same key returns the same result and never creates a second charge. Rate limiting on auth, pay and order endpoints. CORS not needed (mobile only). No secrets in the repository. Production secrets exist only on the server. Dependencies: only well-known packages; run composer audit before release.

### App conventions:

Feature folders lib/features/<feature>/{data,domain,presentation}. All text through ARB files (az/en/ru); no hard-coded UI strings. Totals shown to the user come from the server Order, never computed on the

client as the source of truth (the cart preview may compute for display only). Loading, empty and error states on every screen; no raw server errors shown. Money only through formatMoney(int). Release builds require HTTPS API_BASE_URL. Each PR: flutter analyze clean, flutter test green.

Definition of done for every task: code merged into develop, tests green, status ticked in section 2, LOG.md updated, no TODO left for core behaviour.

## 7. TASKS (do in order; each task = one branch = one PR)
### T01 infra/dev-stack (backend, Phase A)

Scope: infra/docker-compose.yml plus infra/php/Dockerfile for the approved PHP 8.4/Composer dev container, with postgis/postgis:16-3.4 (db/user/password resto, port 5432), redis:7 (6379), optional getmeili/meilisearch:v1.10 (7700). Update backend/.env.example for pgsql + redis ( CACHE_STORE=redis, QUEUE_CONNECTION=redis, REDIS_CLIENT=predis + composer require predis/predis ). README section "Local run". Enable PostGIS via a migration ( CREATE EXTENSION IF NOT EXISTS postgis ). Done: on a clean clone, follow README Local run: prepare the ignored local env, run docker compose -f infra/docker-compose.yml up -d --build --wait, then composer install, php artisan key:generate (new env only), php artisan migrate and php artisan serve inside the php container. PostgreSQL/PostGIS and Redis must actually work; php artisan test and ./vendor/bin/pint --test must pass. No T02+ endpoint is part of T01.

**T01 security verification (2026-12-11):** Require Laravel `^13.46` within major 13. Composer policy keeps advisory blocking and audit failure enabled and fails on unreachable policy sources. On 2026-12-10 Murad approved two proposed metadata exceptions (`PKSA-4hy6-m98j-dz9f`, `PKSA-8qx3-n5y5-vvnd`). After installing Laravel 13.46.0, fresh unfiltered installed/locked audits on 2026-12-11 returned no advisories, so those exceptions were not retained in the final configuration. No package/advisory/severity ignore is configured. Recheck at T23/before release; never introduce suppressions or disable security policy silently.

### T02 be/api-base (+ contract/health-logout)

Scope: /api/v1 prefix; unified error format (exception handler for validation, auth, not found, throttle, 409); Accept-Language middleware; resource and pagination helpers; GET /api/v1/health (JSON {"status":"ok"}, also checks DB). Contract PR (separate branch contract/health-logout ): add GET /health and POST /auth/logout; update mock smoke test. Done: tests for 404, 422, 401, 429 shapes; health returns 200; contract lints ( npx @redocly/cli lint docs/api/openapi.yaml ) and mock smoke test pass.

### T03 be/auth-otp (+ app/real-auth)

Scope: users + otp_codes migrations; Sanctum; POST /auth/otp/request (204), POST /auth/otp/verify (top-level token, user ), POST /auth/logout, GET / PATCH /me; SmsSender interface with LogSmsSender (local) — real SMS provider is NOT implemented (section 8); rules from section 6. Staff and admin

log in with the same OTP flow (role comes from the user row). Seeder: 1 admin, 1 staff user per demo restaurant (after T05), fixed test phones. App: app/real-auth branch: call POST /auth/logout on logout; run the app against the real backend ( API_BASE_URL=[http://10.0.2.2:8000/api/v1](http://10.0.2.2:8000/api/v1) ). Done: feature tests (success, wrong code, expired, attempts limit, rate limit, unauthenticated /me, logout revokes token); app logs in on the emulator against the real backend with code 123456 and session survives restart.

### T04 infra/ci

Scope: .github/workflows/ci.yml : job backend (PHP 8.4, postgres service, composer install, pint --test, php artisan test ); job app (Flutter 3.50.1: flutter analyze, flutter test in apps/customer ); run on PRs to develop. Done: a PR shows green checks; failing code shows red.

2026-12-12 T04 acceptance record: PR #18 actual RED run 48960312259 failed only the deliberate temporary assertion (225 existing tests still passed); after removing that file, actual GREEN run 48960630904 passed both backend (225 tests/3587 assertions, Pint70, strict validate/audits, separate real PostgreSQL/PostGIS migration+DB-health smoke) and Flutter (analyze/103 tests). Existing SQLite test-isolation guards, backend/app source and locks are unchanged. Details: [T04 verification](verification/T04_CI.md). This checkbox becomes formal completion only when final exact-head-green checked PR #18 merges into develop; final run/merge metadata is retained in the PR. Main remains release-only; T05 is a separate next task, not started here.

### T05 be/restaurants-menu

Scope: migrations for restaurants, translations, cuisines, tables, categories, items, discounts, staff (section 5); models, resources, seeders (5 demo restaurants in Baku with real-looking coordinates, 3-4 categories each with kind, 25+ items, 6 tables each, az/en/ru text, some discounts, 1 staff user each). Endpoints: GET /restaurants/{id}, GET /restaurants/{id}/menu (categories with items; active discount gives discount_percent and discounted_price_minor ), GET /tables/resolve?token= (restaurant + table). Add the newest-first note to the reviews description in the contract. Done: response shapes identical to the contract examples; tests incl. inactive restaurant 404, discount outside date range, unknown token 404.

2026-12-12 Murad-approved T05 clarification: when several discounts are active for one item, use only the highest percent (do not stack). Preserve the exact integer half-up formula from section 3 and inclusive starts_at/ends_at window. A restaurant with no cover image returns explicit cover_image_url: null; align the existing Restaurant schema with section 5 through separate contract/t05-restaurant-shapes PR (nullable:true, no rename/removal). Existing Flutter parsing already accepts null. The contract PR also documents newest-first reviews and updates mock metadata/shape checks; real restaurant/menu/QR endpoint tests follow in the same T05 backend PR series. This is not a T05 completion checkbox or review-backend implementation (T13).

2026-12-12 T05 technical contract follow-up: document the existing tables/resolve FormRequest and varchar capacity as token maxLength:255 plus the existing normalized 422 ValidationError response, through separate contract/t05-qr-validation PR. No new field/endpoint/business rule is introduced. Update mock metadata and negative request checks; the same backend PR series tests valid unknown255→404 and invalid256→422/object errors. T05 remains incomplete until its backend acceptance/checked merge.

2026-12-12 T05 acceptance candidate: backend431tests/7741assertions/Pint115, strict validate/both uncached audits/dev-stack and Flutter analyze/103 pass. Five new test classes guard BEFORE refresh;25 unsafe configuration cases prohibit DB connection. Actual disposable PG verifies legacy preservation/generated geography/raw updates/owned-only rollback/reapply/idempotent seed plus53HTTP cases and fractional model-scope boundaries. Guarded primary LOCAL resto DB received exactly4additive migrations and repeat-stable demo seed: existing1admin/user columns/indexes/auth rows/env/key preserved,5staff added,26readonlyHTTP cases pass. Static focused reviews at8769ebf close P2 findings with no remaining actionableP1/P2; not independent execution/GitHub approval. Contract19/21 merged with exact-head/postmerge green; details [T05 verification](verification/T05_RESTAURANTS_MENU.md). This checkbox is formal ONLY when final exact-head-green checked backendPR20 merges into develop; final SHA/run/merge metadata stays in that PR to avoid recursive docs commits. Main/release, app discovery switch, realSMS/device/reviews/orders/deploy remain untouched. T06 is next, not started.

### T06 be/search-budget

2026-12-19 contract/t06-search-validation: public list query bounds and 422 documented; default distance uses ID order without coordinates. Radius needs both coordinates. Mock checks validate shape only. Backend filter, pagination and real PostgreSQL/PostGIS acceptance are separate; the contract does not complete T06.

Scope: GET /restaurants with q (restaurant or item name, ILIKE in current locale), min_budget_minor, max_budget_minor (on avg_price_per_person_minor), cuisine, has_discount, lat / lng / radius_m (PostGIS ST_DWithin, distance_m in results), sort (distance|rating|price_asc|price_desc), page / per_page (max 50), correct meta.total. restaurants:recalc-prices command + automatic recalculation. GIST index on location. Done: filter tests (each filter alone and combined), pagination returns different rows on page 2 with correct total, distance sort works.

2026-12-19 T06 acceptance: [verification](verification/T06_SEARCH_BUDGET.md). Backend 478 tests / 8371 assertions, Pint121, validate, both uncached audits, dev-stack and Flutter analyze/103 passed. Real PostGIS + 37 disposable and 34 primary HTTP cases passed. Checkbox takes effect on checked develop merge only. T07 handles app integration.

### T07 app/use-real-backend

2026-12-19 integration dependency: T07 requires real review reads before T13. The public GET already in OpenAPI now reads an indexed reviews table, sorted by created_at then ID descending, 20 per page. No seeded or synthetic reviews on the primary DB. User/restaurant FKs and unique positive order_id are in place. T08 must add the order FK after creating orders (refuse orphans). POST, served-order eligibility, transactional rating/count updates and profile remain T13. No review write endpoint in T07.

Scope: run list/detail/reviews against the real backend; fix anything the mock

hid (pagination, filters, empty states, locale text); add API_BASE_URL instructions to the app README; keep mock mode available. Done: on the emulator the list shows the 5 seeded restaurants, filters change results, detail opens, Google Maps/Waze buttons work with real coordinates.

2026-12-19 T07 acceptance: [Android evidence](../apps/customer/verification/t07-real-discovery.md). Default real API list/detail/reviews, optional explicit debug mock. Real five-venue list, filter change, localized names, empty result, page requests, detail, empty reviews and coordinate handoff passed. Native Maps and absent-Waze Chrome fallback, not Waze itself. Flutter analyze/106 passed. Effective only on checked develop merge.

### T08 be/orders

2026-12-19 contract/t08-order-fields: return the existing per-line note as an optional nullable OrderItem.note for the customer and kitchen. Document 429 on order creation/reads and 422 on invalid history pagination. No renamed fields or changes to prices, status transitions or payment routes.

Scope: orders + order_items; POST /orders (validates every item belongs to the table's restaurant and is available, quantity >= 1, computes subtotal, discount, coupon (if coupon_id valid and owned by the user), total on the server; freezes unit prices; transaction), GET /orders (own, paginated), GET /orders/{id} (own only). Status state machine class (section 3) with a unit test for every allowed and forbidden transition. Done: tests: foreign-restaurant item rejected, unavailable item rejected, discount math, other user's order 404/403, stable totals if menu changes later.

2026-12-19 T08 acceptance: [orders evidence](verification/T08_ORDERS.md). Coupon storage and single-use redemption at order creation are required here; T14 reuses this table and adds earning and loyalty, not a second redemption. T08 adds the order FK to reviews. Tests 649/9122, Pint138, Flutter106, real PostgreSQL/HTTP (23 isolated including concurrent coupon use; four primary checks). Effective only on checked develop merge.

### T09 app/menu-cart

Scope: menu screen (category tabs, item cards, discount shown as struck-out old price + discounted price), +/- controls, Riverpod cart bound to restaurant and

table (adding from another restaurant asks to clear the cart), bottom bar

"Cart (N) total", cart screen with per-item note. Done: unit tests for cart totals with discounts; widget tests for add/remove; works on 320 px width in az/en/ru.

2026-12-19 T09 acceptance: [menu and cart](../apps/customer/verification/t09-menu-cart.md). Real Android demo menu in three languages, discount, quantity, notes, removal; 320 px tests at 100% and 200% in each language. Table binding is tested with resolved fixtures; scanning follows in T10. Prices are estimates only. Effective on checked develop merge.

### T10 app/qr-scan

Scope: mobile_scanner, camera permission flow, parse https://<QR_HOST>/t/<token> ( QR_HOST configurable), call GET /tables/resolve, store restaurant + table context ("Table 5"), open the menu; invalid QR error screen; debug-only manual token entry. Provide a QR generator script ( backend artisan command tables:qr-pdf {restaurant} that prints QR codes for tables — implement in T21 or simple version here). Done: scanning a printed/seeded QR on a device or emulator camera image opens the right menu; denied permission and bad QR show friendly errors.

2026-12-19 T10 acceptance: [camera and QR evidence](../apps/customer/verification/t10-qr-scan.md). Real Android camera input: denied permission → retry → grant → actual seeded table QR → real menu with table 5 → bound cart. Invalid QR and conflict paths covered by tests. Production printable QR command remains in T21 as allowed above. Effective only on checked develop merge.

### T11 be/staff-orders

2026-12-19 contract/t11-staff-errors: document 422/429 on both staff order operations plus 401/404 on status updates. No change to the five permitted PATCH targets. Unknown status data is malformed (422); known but prohibited state changes are conflicts (409). The backend PR in this series must prove role and restaurant boundaries. This contract does not complete T11.

Scope: staff role checks; GET /staff/orders?status= (only the staff member's restaurant), PATCH /staff/orders/{id}/status (allowed transitions only; kitchen cannot set paid / refunded ). Done: tests: staff of restaurant A cannot read or change restaurant B's orders,

forbidden transitions return 409, guests get 403.

2026-12-19 T11 acceptance: [staff order evidence](verification/T11_STAFF_ORDERS.md). Matching staff role, restaurant assignment and membership, private list and transactional PATCH. Two concurrent accepts returned 200 and 409. Staff cannot set payment/refund states. Active on checked develop merge only.

### T12 app/checkout-order

2026-12-19 dependency: the existing GET /me/coupons contract is needed by checkout before T14. The authenticated read uses T08 storage, returns only the caller's coupons (empty if none), and reflects expiry without writing. Earning and loyalty remain T14. Backend 45046d36: 707 tests / 9931 assertions, Pint143, strict validation, both fresh audits, dev-stack, Flutter analyze/168, ten disposable PostgreSQL HTTP checks including consumption and one primary 401. No primary coupons created. Mobile acceptance is recorded below.

Scope: checkout screen from the cart (restaurant, table, items, subtotal, discount, coupon selector via GET /me/coupons — empty until T14, total), login required here if not signed in, POST /orders, order status screen polling GET /orders/{id} every 5 s with the status steps. Done: on the emulator an order is created against the real backend and appears in GET /orders; totals shown are the server's.

2026-12-19 T12 acceptance: [checkout and status](../apps/customer/verification/t12-checkout.md). Android real LOCAL order, successful detail poll and history; server subtotal 2502, discount 500, total 2002 qəpik. Created, not paid. Effective on checked develop merge only.

### T13 be/reviews + app/reviews-profile

2026-12-19 backend: [review verification](verification/T13_REVIEWS.md). Authenticated POST uses the existing ReviewCreate schema, requires an owned served order at this active venue and returns 422 for duplicates or ineligible orders. T07 provides public GET. Mobile evidence below.

Backend: POST / GET /restaurants/{id}/reviews : only a user with a served order of that restaurant, one review per order, rating 1-5; update restaurant rating / reviews_count; list newest first. App: profile (name, language, logout), order history ( GET /orders ), write a review after served, loyalty progress "7/10" ( GET /me/loyalty, T14). Done: backend tests (no order => 422/403, duplicate => 409/422); app shows the new review on the restaurant page.

2026-12-19 T13 acceptance: [Android review and profile](../apps/customer/verification/t13-reviews-profile.md). Profile update, private history, served review and refreshed public restaurant page verified on an isolated LOCAL server. Loyalty UI tested with fixture data pending T14. Effective on verified develop merge only.

### T14 be/coupons-loyalty

Scope: loyalty_progress, coupons; rules in section 3; GET /me/coupons, GET /me/loyalty; coupon applied in POST /orders; hook called when an order becomes paid (T15) and on refund. Done: tests: counter 9->10 issues a 500 coupon and resets; orders under 3000 do not count; refunded order does not count; coupon used once; expired coupon rejected; total never below 0.

2026-12-19 T14 acceptance: [loyalty evidence](verification/T14_LOYALTY.md). Existing T08 redemption and T12 reads, authenticated GET /me/loyalty, one credit per eligible order, 90-day rewards and one-time reversals. Staff cancellation wired. T15 must call Loyalty::synchronize after saving paid/refunded within the same transaction. Effective on checked develop merge.

### T15 be/payments-sandbox

2026-12-19 contract/t15-payment-sandbox: preserve the required UUID Idempotency-Key and method; document 422/429/503. Add the signed sandbox callback and owner-only local/staging completion operation. A 202 acknowledges intake, not payment. Neither the example signature in the stateless mock nor a client action is proof of bank settlement. Runtime implementation and backend contract tests follow in the T15 backend PR.

Scope: PaymentProvider interface (create session, verify webhook, refund), FakeProvider (sandbox). POST /orders/{id}/pay with required Idempotency-Key : creates the payment + session, returns PaymentSession ( client_payload : {"provider":"fake","session_id":"..."} ); same key returns the same response. POST /webhooks/payment : HMAC-verified, queued, idempotent; on success order created->paid, payment succeeded, loyalty hook, kitchen event (T17), payout row (T20). Dev-only endpoint POST /dev/payments/{session_id}/complete (only when APP_ENV is local or staging) that triggers the same internal path as the webhook. Document it in docs/api/dev-endpoints.md. A real provider is a later class implementing the

interface (section 8). Done: tests: duplicate /pay with same key = one payment; duplicate webhook = one paid transition; bad signature rejected; paying another user's order forbidden; paying a non- created order => 409.

2026-12-19 T15 acceptance: [sandbox verification](verification/T15_PAYMENTS.md) and [development endpoints](api/dev-endpoints.md). Test provider only. Two HTTP servers and real Redis workers verified duplicate session, payment and refund handling. T15 records the pending payout and reversal required by the payment transaction; T20 still owns reporting and reconciliation checks. PaymentSettled is the after-commit hook for T17, not a live broadcast. Effective on verified develop merge.

### T16 app/payments

Scope: payment screen: Google Pay (Android) / Apple Pay (iOS) button via the pay package (production wiring waits for the provider, section 8). In debug builds a "Simulate payment" button calls the backend dev endpoint with the session id. POST /orders/{id}/pay uses a fresh uuid Idempotency-Key per attempt (reuse it on retry of the same attempt). After success poll the order until paid. Disable the button while a request is in flight. Done: on the emulator: order -> simulate payment -> order shows paid; double tap sends one request; failure shows a retry option.

2026-12-19 T16 acceptance: [customer payment verification](../apps/customer/verification/t16-sandbox-payments.md). On Android a deliberate lost response, double taps and one explicit retry produced one paid sandbox order through Redis and a confirmed GET. Native pay buttons are inactive previews, not live wallet wiring. Effective on verified develop merge.

2026-12-19 contract/t17-broadcast-auth: document the staff-only HTTP handshake POST /broadcasting/auth at the server root, with Sanctum bearer, socket_id and channel_name. The top-level auth response is required by the Pusher protocol. Existing /api/v1 endpoints are unchanged. WebSocket frames remain outside REST; T17 must exercise a real subscription and refusal.

### T17 be/realtime-kitchen

Scope: Laravel Reverb; private channel restaurant.{id}.orders (authorization: only that restaurant's staff); events OrderCreated (when paid) and OrderStatusChanged; write docs/api/realtime.md (channel, auth endpoint /broadcasting/auth with Sanctum bearer, event payloads = Order resource). Done: a test script/client receives an event when an order becomes paid; unauthorized subscription is refused.

2026-12-19 T17 acceptance: [private channel protocol](api/realtime.md), [verification](verification/T17_REALTIME.md). Two real Reverb runs delivered paid and accepted order snapshots only to the correct venue. Rebuild the development PHP image for pcntl. T19 must separately measure tablet display latency. Effective on verified develop merge.

### T18 app/shared-core

Scope: move API client, models ( Order, Restaurant, ...), formatMoney, theme and storage into packages/resto_core; customer app depends on it. Keep it simple. Done: customer app behaves exactly as before; all tests green.

2026-12-19 T18 acceptance: [resto_core](../packages/resto_core/README.md), [customer regression](../apps/customer/verification/t18-shared-core.md). Shared models, API, auth/session, secure storage, locale, theme and integer money are consumed through the package. Flutter customer 229 tests plus 4 package tests and a repeat of the real Android sandbox flow. Effective on verified develop merge.

### T19 app/kitchen-orders (apps/restaurant)

Scope: new Flutter app az.resto.restaurant; staff OTP login; three columns (New, Preparing, Ready); order cards (table, items, notes, time); status buttons ( PATCH /staff/orders/{id}/status : accept, preparing, ready, served); sound and visual alert for a new order; keep the screen awake ( wakelock_plus ); landscape tablet layout; real-time through Reverb (Pusher protocol, docs/api/realtime.md ) with a 5-second polling fallback. Done: a paid test order appears within 3 s; pressing a button changes the status in the customer app.

2026-12-19 T19 acceptance: [two Android devices](../apps/restaurant/verification/t19-kitchen.md). LOCAL payment-to-card estimate 925–1178 ms, real Reverb frame and customer receipt updated after kitchen acceptance. Physical audibility and iOS not verified.

### T20 be/payouts-split

Scope: payouts ledger row per succeeded payment using the formulas in section 3 ( gross, commission = intdiv(gross*5,100), restaurant share, coupon funded by platform); reversal row on refund; payouts:summary {restaurant} artisan command that prints totals per restaurant for a date range. Done: tests: payments of 3000, 3333, 1 qepik and with coupon: restaurant share + commission == gross always; refund creates a reversal.

2026-12-19 T20 acceptance: [payout report and reconciliation](verification/T20_PAYOUTS.md). Read-only CLI, inclusive Baku posting dates, integer splits and reversal offsets. No bank settlement.

### T21 be/admin-tools

Scope: easiest way to add a restaurant with menu: try Filament admin (check it supports Laravel 13 first); if not, implement artisan import from CSV/JSON ( restaurants:import file ) plus tables:qr-pdf {restaurant} that outputs a printable PDF/PNG set of table QR codes ( QR_BASE_URL/t/<token> ). Done: a new restaurant with menu and tables can be created in 15 minutes and QR codes are printable.

2026-12-19 T21 acceptance: [operator steps and verification](verification/T21_ADMIN.md). Prepared JSON to printable PDF in 22 seconds, 7/7 rendered codes resolved to the correct table. Physical print test pending.

### T22 infra/staging

Scope: production Dockerfile (PHP 8.4, Octane/FrankenPHP or php-fpm+nginx), docker-compose.prod.yml (or managed services): 2 API containers behind a load balancer (nginx/Caddy or cloud LB), managed or containerized PostgreSQL + Redis with backups, Reverb process, queue worker ( php artisan queue:work ), HTTPS, secrets only on the server, deploy script or GitHub Actions deploy, Sentry, GET /health monitored. Server and domain purchase are manual (section 8); write the exact manual steps in infra/README.md. Done: staging URL answers /api/v1/health; deploy from develop is one command.

2026-12-19 T22 preparation only: [staging runbook and verification](../infra/README.md). Isolated HTTPS, two FPM backends, shared Redis, WSS and PostgreSQL restore tested locally. **T22 remains unchecked** pending an authorized Linux server, trusted TLS, server-only settings, deployment and external health check.

2026-12-19 T22 follow-up: no website or purchased domain required for the mobile pilot. Use an owner-controlled stable IPv4 with an IP SAN and automated renewal; an owned DNS name remains optional. Both identities, private publishing, mismatch rejection and certificate replacement passed in disposable local stacks only. See [operator steps](../infra/README.md#domain-free-staging-for-the-mobile-apps).

### T23 be/hardening + load test

Scope: rate limits on auth/pay/orders; validation review; fix N+1 queries (list, menu); indexes (restaurants location, orders restaurant+status, payments idempotency); composer audit; k6 load script (200 concurrent users: list -> menu -> create order) with results in docs/load-test.md. Done: error rate under 1% in the test; documented p95 latency; no known critical audit findings.

2026-12-19 T23: Murad explicitly authorized local T23 while T22 external acceptance remains open. [Isolated k6 measurements and validation](load-test.md): 200 simultaneous VUs, 600 journeys, 1800 requests, 0 errors, HTTP p95 921.32 ms, journey p95 2622.05 ms on the final run. All three PostgreSQL index definitions checked, list/menu query budgets 4/6, both Composer audits clean. Not a staging or production benchmark.

### T24 app/release-prep

Scope: app display name "Resto", icon, splash, Android release signing (keystore stored OUTSIDE the repo and backed up in two places; passwords in a password manager), AAB/APK release build with HTTPS staging URL, iOS build only

if a Mac and Apple account exist, store listing texts and screenshots in az/en/ru, privacy policy text (the apps collect phone numbers). Done: signed release APK installs and runs against staging.

2026-12-19 T24 local preparation only: [Resto branding, release safeguards and pilot material](release/README.md). Android debug screenshots in three languages are not a signed release. T24 remains unchecked pending T22 HTTPS staging, approved signing and backups, signed builds and device acceptance. No publication.

### T25 qa-e2e

Scope: run and record these scenarios on staging with real devices where possible: (1) browse/search/filter without login, (2) QR scan -> menu -> cart,

(3) login with OTP, (4) order, (5) sandbox payment, (6) kitchen app receives order, (7) status changes reach the customer, (8) review after served,
(9) coupon after 10 qualifying orders (seed 9 first), (10) az/en/ru UI check on a small screen, (11) real Waze/Google Maps on a phone, (12) denied camera/location permissions. File bugs as GitHub Issues; fix; then merge develop into main (resolve the known main / develop divergence carefully) and tag v0.1.0-mvp. Done: all 12 scenarios pass; tag created.
## 8. WHAT CODE CANNOT SOLVE (must be handled by people; do not fake it)

1. Company registration (MMC): needed for bank, payment provider, Apple organization account.
2. Payment provider/bank contract that supports Apple Pay, Google Pay, split payments to restaurants, refunds, webhooks and a sandbox. Until it exists the app runs on FakeProvider. Questions to ask every provider: Apple/Google Pay support and Flutter SDK; split/marketplace payouts or funds first to us; own fees and who bears them against our 5%; sandbox and test cards; refund API; settlement days; required documents; fiscal receipt handling.
3. Legal/accounting advice: handling restaurants' money, fiscal receipts, taxes, personal data storage rules. This plan does not give legal advice.
4. Real SMS provider for OTP (Azerbaijan gateway). Implement SmsSender for it only after a contract exists.
5. Domain ( resto.az not purchased; QR host and app ID depend on it), hosting account, DNS.
6. Store accounts: Google Play Console, Apple Developer (organization account may need a D-U-N-S number: allow weeks).
7. Restaurant agreements: menu data, number of tables, tablet for the kitchen app, whether the restaurant uses a POS (no POS integration in this plan).
8. Independent review before real money: before any real payment or payout

goes live, an experienced engineer must review authentication, order pricing, payments, webhooks and payouts. Sandbox demos are fine without it; real money is not.

9. Repo administration: the repository belongs to the GitHub account IslamCabarli. Murad should be given the Admin role (or ownership should be moved to an organization both founders control); the repo is currently public: decide deliberately whether it should be private, and never commit secrets.
## 9. FIRST MESSAGE TO SEND TO THE AI

I am Murad. Above is the full master plan for Resto. Read it completely. Current task: T01 infra/dev-stack. My machine: Windows, Docker Desktop installed (or: not yet), PHP 8.4 + Composer in the project Docker dev container (approved T01 runtime), Flutter 3.50.1, Android emulator Resto_API_36, bun installed. Start by asking me the 3 questions you need before coding, then give me the files one by one.