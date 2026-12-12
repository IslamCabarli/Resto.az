# T05 — Restaurant / menu / QR verification

Date: 2026-12-12. Sole owner: Murad (`mmmurto`). Source PDF remains read-only; master plan is canonical.

## Completion boundary

This acceptance candidate becomes formal T05 completion only when the **final exact-head-green checked backend [PR20](https://github.com/IslamCabarli/Resto.az/pull/20) merges into develop**. Final head/run/check IDs, merge SHA, tree equality and post-merge evidence are retained in that PR and final handoff, avoiding a recursive documentation commit after CI. Main is release-only. The resulting count is **5/25 tasks**, not product readiness. No T06 work is authorized here.

## Delivered scope

- Four new migrations, twelve catalog/menu/table/staff tables, native CHECK/FK/unique/index constraints and the existing nullable users.restaurant_id FK. Old migrations, user fields/indexes/fillable/auth behavior and dependency locks are unchanged.
- PostgreSQL location is stored generated geography(Point,4326), derived from lng/lat; raw writes and WithoutModelEvents seeding remain synchronized. SQLite omits geography only for isolated testing. No GIST index/recalculation command or hooks (T06).
- Models/factories include natural parent+locale translation identity and original-key-safe updates/refresh/delete, composite staff pivots, enums and integer money casts. No invented translation/pivot IDs or timestamps.
- Exactly three public GET routes under /api/v1: /restaurants/{restaurantId}, /restaurants/{restaurantId}/menu, /tables/resolve?token=. No list/search, mutations, reviews implementation, orders or deployment.
- Active-only visibility; malformed/oversized signed-bigint IDs rejected before lookup; leading zeros supported. Guest and invalid-bearer requests remain public. Exactly fifteen Restaurant fields, cuisine codes, explicit nullable cover_image_url/distance_m, AZ/EN/RU with AZ fallback, stable sort+id, unavailable items retained.
- Highest active percentage only (1–90), no stacking; inclusive starts/ends and one immutable instant per response. Integer formula remains `intdiv(price_minor * (100 - percent) + 50, 100)`. No active discount gives both discount fields null. Cross-restaurant links are ignored. Service and model scope retain fractional-second SQL precision.
- Required query token, maximum255 characters, invalid422/object errors, unknown/inactive404. Success and normalized failures use no-store. QR/private model fields are not returned or logged.

## LOCAL fictional data

Five explicitly fictional Bakı venues, invented addresses and plausible coordinates, not real partners. Each has four category kinds (starter/main/drink/dessert),28items,6numbered tables and1kitchen staff. Totals:20categories/60translations,140items/420translations,120available+20unavailable items,30tables,5staff memberships,15discounts. Restaurant translations15; demo cuisine1/3translations. Images null; rating/review counts zero.

Initial available-item integer-average budgets (starter+main+drink, not dessert or discounts): **2670,2820,2970,3120,3270 qepik**. General automatic recalculation remains T06. Overlapping10%/20% main-item fixtures select20%; drink15%.

Both seed entry points guard LOCAL before writes; combined auth/catalog failure is transactional. Existing users are never promoted/reassigned, and incompatible identities/content/memberships cause sanitized refusal rather than overwrite. Replays preserve IDs, QR values, all row content/timestamps and discount dates. QR creation uses random_bytes(16),128bits,32hex characters, lazily on first insertion. Windows are anchored on initial creation (yesterday through day+30), never automatically extended. Do not erase/reset data to overcome a refusal.

## Evidence kept separate

### 1. Isolated unit/feature and local gates

Lead-executed Docker PHP8.4.28 / Composer2.11.3, Laravel13 locked source:

- **431 tests / 7741 assertions**, Pint **115** PHP files.
- Strict Composer validation; fresh uncached installed and locked audits clean, no advisory/package/severity/unreachable ignore.
- Actual existing dev-stack DB/PostGIS/cache/queue nonce probe passed.
- Flutter3.50.1 analyze and **103 unit/widget tests** passed. Existing nonfatal sort-option hit-test warnings are historical, not hidden or new device acceptance.
- All eight local gates exit0; backend/infra env files internally hash-compared unchanged, no hash/content published.

All five new RefreshDatabase classes reject non-testing, non-SQLite, non-:memory: and nonempty URL configurations **before refresh work**. Original guards/assertions remain; strict URL handling also rejects string0. A separate unit class uses no RefreshDatabase/setup/refresh invocation:25unsafe configuration combinations call only hooks, with DB::connection forbidden; **25cases/121assertions** passed. It does not run an intentionally destructive wrong-target refresh.

First integrated suite:393passed/11failed/6865assertions. Repairs retained assertions: reverse dependent T05 migrations around the historical T03-only migration round trip; clear Symfony injected EN default without forcing an AZ header; compare persisted rows on both sides of seed snapshot; resolve Schema mock before its DB-manager dependency. Next404/6951 passed. Subsequent review-driven pre-refresh safety and model precision repairs produced431/7741. No merged migration, production auth or locale workaround was introduced.

Repository-root gate commands (inside Resto.az):

```sh
docker compose -f infra/docker-compose.yml exec -T php php artisan test
docker compose -f infra/docker-compose.yml exec -T php php ./vendor/bin/pint --test
docker compose -f infra/docker-compose.yml exec -T php composer validate --strict
docker compose -f infra/docker-compose.yml exec -T php composer --no-cache audit --format=json
docker compose -f infra/docker-compose.yml exec -T php composer --no-cache audit --locked --format=json
docker compose -f infra/docker-compose.yml exec -T php php tools/verify-dev-stack.php
# apps/customer: flutter analyze --no-pub; flutter test --no-pub --reporter expanded
```

Implementation initially lived in a sibling not mounted by Docker; its php-l checks were syntax only. After committing/integrating, the feature branch was moved to PRIMARY, and actual model autoload/source presence verified before all application execution. Tested backend snapshot **8769ebf2679d581eeff2196275043ed19553a309** is unchanged by later contract-parent integration/documentation; final CI still must run at final PR head.

### 2. Actual disposable PostgreSQL/PostGIS + HTTP

A unique empty owned DB on existing resto-dev PostGIS service (not primary resto): migrate legacy7, insert a synthetic populated legacy user, apply new4, compare whole-row digests/columns/indexes. Verify generated geography on raw insert/update. Roll back **only the four new migrations in this disposable DB**, retain auth/users/PostGIS, reapply. Combined seed twice produced identical all-table snapshots, QR/dates/timestamps, counts and budgets. Scope exact and ±1microsecond boundaries also verified with real PG.

Independent loopback PHP HTTP socket server, actual Laravel/PG: **53cases**, all5restaurants/3locales/menu/QR, default/unsupported locale and invalid-bearer public access, expired/cross-linked discount exclusion, unknown/inactive/malformed/overflow404 and missing/array/oversized422/object errors. Access output disabled so GET QR secrets never enter probe logs. Only owned server/probe/directory/database removed; cleanup exit0, env files unchanged. This is not a PostgreSQL PHPUnit suite or native app test.

Initial probe was refused at boot because unquoted LOG_CHANNEL=null was interpreted as native null. Harness quoted the existing null-channel name; docker-copy root-owned temporary file was removed by exact owned path only, then future probes used a private user-owned directory. No host permission/security changes. Failed run did not reach migrations and its created empty DB was dropped. Final native probe passed and cleanup succeeded.

### 3. Actual primary LOCAL additive application

Guarded APP_ENV=local / pgsql / internal hostdb / current_database=resto. Existing references were null, T05 tables absent, exactly four pending migrations. Pretend SQL was read in full before apply: only new tables/constraints/indexes and users FK; no DROP/TRUNCATE/DELETE/UPDATE/reset.

Actual apply: **4new migrations**, existing **1demo admin** whole row, user columns/indexes, OTP/token rows preserved; **5staff added**. Combined seed twice identical; generated geography matches all coordinates. **26read-only primary HTTP cases** (health, five details in three locales, five menus, five QR resolutions) passed through an owned loopback server, then server/temp cleanup exit0. Existing phone/API processes, unrelated data/volumes and host5432 owner were not cleared/stopped. No primary rollback/migrate:fresh/global cache flush. Env/key unchanged. Populated legacy-field preservation is additionally shown with the synthetic disposable fixture, not misattributed to real customer data.

### 4. Contract series and GitHub evidence

- [PR19](https://github.com/IslamCabarli/Resto.az/pull/19), head3cf7546, merge **76d3d6643120ddc2b6bdaf809735c4293cbcd57e**: only nullable cover/newest-first semantic metadata. Mock21HTTP+2metadata, Redocly2.90.0 exit0/29baselinewarnings; actual CI [48971803485](https://github.com/IslamCabarli/Resto.az/actions/runs/48971803485) and postmerge [48972737217](https://github.com/IslamCabarli/Resto.az/actions/runs/48972737217) success.
- [PR21](https://github.com/IslamCabarli/Resto.az/pull/21), headf6944bb, merge **1ff68c98216e01cfa2a14e0c5b635ec1718e5a76**: only existing QR max255/422 semantic additions. Mock23HTTP+4metadata, same lint29warnings; actual CI [48977456082](https://github.com/IslamCabarli/Resto.az/actions/runs/48977456082), postmerge [48977817272](https://github.com/IslamCabarli/Resto.az/actions/runs/48977817272) success. Backend contract boundary regressions are in the same PR20 series.
- Each contract was programmatically compared against its parent after removing only the two expected additions. No other semantic YAML changes. Actual contract branch gates were225backend/3587/Pint70+Flutter103, not falsely labeled431. Owned Prism4014 was stopped; primary4010/4011 untouched. **Stateless Prism does not prove real review order, discount logic or DB behavior.**
- Backend intermediate8769 actual CI [48976880870](https://github.com/IslamCabarli/Resto.az/actions/runs/48976880870) succeeded. It is not the final documentation-head gate; final exact-head job IDs and checked merge remain in PR20 metadata.

### 5. Static review and merge discipline

Independent read-only schema/seeder and API reviewers at immutable8769 closed historical-auth-fixture and pre-refresh P2 findings; no remaining actionable P1/P2 within scope. Fractional model scope P3 fixed; QR documentation P3 resolved separately through contract21. Reviewers ran no tests/network/DB and produced no GitHub approval; execution above belongs to lead.

Final merge requires clean declared scope, local/remote exact head/base/author/review/status/main checks, both real GitHub jobs SUCCESS at exact final head, Ready transition then fresh checks and expected-head merge into develop only. No direct shared/force push, branch-protection/admin bypass or main release. Verify merged tree/ancestry, postmerge CI, then delete only own task refs.

## Explicit non-evidence / next boundary

Mobile auth remains real, restaurant discovery remains explicit debug mock untilT07. No app library/dependency/SDK/device/secure-storage/native/provider changes in T05. Review backend belongsT13; public review description alone is not implementation. No real SMS/payment/orders/iOS/production/deployment proof. Next canonical task T06 is not started.
