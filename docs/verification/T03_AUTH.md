# T03 auth candidate verification — Draft / device QA deferred

Recorded 2026-12-12, host UTC+08 (2026-12-11 UTC). This is local-development evidence, not production/provider, Android/iOS or CI acceptance. T03 remains unchecked; neither candidate is to be merged while the agreed emulator proof is missing.

Draft candidates: [backend PR #16](https://github.com/IslamCabarli/Resto.az/pull/16) and [app PR #17](https://github.com/IslamCabarli/Resto.az/pull/17), both targeting `develop`, not merged. Tested code snapshots are backend `cd1392d` and app `8356738`; later handoff/review commits are documentation-only.

## Candidate scope

- Backend branch `be/auth-otp`: Laravel 13.46.0 / PHP 8.4.28, application code PHP 8.3-compatible. Composer 2.11.3 adds only Sanctum 4.5.0 (`^4.5`); other locked versions are unchanged. Advisory policy retains **no ignores**.
- Existing contracted routes only: OTP request/verify, bearer `/me` GET/PATCH, current-token logout. `/`, `/up`, health remain. No SPA/session guard or Sanctum CSRF-cookie route.
- App branch `app/real-auth`: real auth/main API 8000 and explicit debug-only public discovery override 4010. No silent fallback or real token/cookie forwarding to discovery; absent override means main API. Non-debug builds reject override; release main requires HTTPS.
- Original migrations/PDF, real `.env`/key, Supabase/host 5432 owner, payment/provider credentials and `main` are unchanged; primary volumes are preserved, not deleted/recreated.

## Independently rerun local gates

Run backend commands from repository root:

```powershell
docker compose -f infra/docker-compose.yml exec -T php php artisan test
docker compose -f infra/docker-compose.yml exec -T php php ./vendor/bin/pint --test
docker compose -f infra/docker-compose.yml exec -T php composer validate --strict
docker compose -f infra/docker-compose.yml exec -T php composer --no-cache audit --format=json
docker compose -f infra/docker-compose.yml exec -T php composer --no-cache audit --locked --format=json
```

| Check | Observed |
|---|---|
| Backend tests | 225 passed / 3,587 assertions; original 95 retained |
| Pint | PASS, 70 files |
| Strict Composer validation | PASS |
| Installed + locked fresh audits | Zero advisories/abandoned, no ignores |
| App `flutter analyze` | No issues |
| App `flutter test --reporter expanded` | 102 passed; original 72 retained |
| Whitespace | `git diff --check` clean |

App commands ran in the separate `app/real-auth` worktree, not the backend checkout's unchanged app. Flutter 3.50.1 / Dart 3.14.0, process-only PATH adjustment; no SDK/package/global PATH changes. The two existing nonfatal `sort-option-priceAsc` hit-test warnings in `restaurant_list_regression_test.dart:77,121` remain; they were not suppressed. These are **local gates**, not GitHub CI; T04 owns CI.

## Real owned PostgreSQL migration / seed

The additive plan was inspected with `php artisan migrate --pretend --no-interaction`, then applied to `resto-dev` only after checking local env, pgsql driver, internal `db` host and `resto` database name.

- Three new migrations are batch 2 / Ran; old migrations are unchanged.
- Original user fields were snapshotted in memory and compared afterward; row count unchanged. This real DB had **0 users before migration**: populated-legacy preservation is covered by feature tests, not claimed from that empty real dataset.
- Auth tables and PostGIS remain present. Existing name/email/password become nullable; legacy columns/unique email index remain. Nullable phone permits preserved legacy users; phone-only native users default to guest.
- Local-only `AuthDemoSeeder` added one synthetic admin. A second run added none. Existing rows are never promoted. Staff/FK linkage waits for T05's restaurant parent schema.
- No `migrate:fresh`, rollback, volume deletion, shared cache/queue clear, DB/Redis restart or existing key regeneration.

## Actual HTTP + PostgreSQL + Redis, including concurrency

An owned temporary harness ran three independent PHP HTTP servers on **container loopback 18031–18033**, same code/database/Redis and a shared **nonce-scoped cache prefix**, plus one nonlocal guard server on 18034. This avoids the primary single-worker server falsely appearing to prove concurrency.

Observed, not mocked:

1. OTP request returned empty 204, created no user; stored code was a valid hash, not plaintext.
2. Three simultaneous correct verifies issued **exactly one token**. Native token hash matched SHA-256 of its secret; consumed-code replay failed 422.
3. Five wrong attempts across parallel batches persisted as 5; subsequent correct code failed 422 and created no user/token.
4. Four parallel requests with one fresh IP produced **204 / 204 / 204 / 429**, exactly three challenge rows.
5. Phone quota held across different real loopback source IPs; IP quota held across different phones; 429 retained positive `Retry-After`.
6. Real `/me`, name/locale update, role injection and another-user ID injection behaved as contracted. Ownership/default guest remained server-authoritative.
7. Revoking token A made A return 401 while the same user's token B and a different user's token remained valid. Each later logout revoked only itself.
8. An `APP_ENV=production` temporary process rejected the known local code even with its local hash present; unconfigured/default log SMS returned safe 503 with debug enabled and rolled back the new challenge. This is a **guard test against the owned development DB**, not a production deployment.
9. Main host **`127.0.0.1:8000`** separately passed request 204 → wrong code 422 → flat auth token/user → `/me` 200 + Russian `Content-Language` → logout 204 → old-token 401 with normalized object errors.

No raw tokens/response bodies, phone values or OTP values were printed by the harness. Random synthetic fixture users/challenges/tokens were removed. All four owned temporary server processes stopped. No global cache/queue clear; HMAC quota keys in the owned nonce prefix expire naturally within the specified TTL. The primary seeded admin was retained.

The primary old Artisan/builtin processes were the only HTTP processes restarted; DB/Redis/container/key unchanged. Readiness initially used too-short timeouts; after restart/cold boot, a single host health request returned 200 in about **4.2 s**. Windows bind-mount startup latency is not a reason to flood a single-worker server with one-second retries. Runtime-healthy is not HTTP-ready.

Scratch harnesses/logs are test evidence, not product deliverables: `t03_apply_schema.php`, `t03_http_concurrency.php`, `t03_host_http.mjs`, `t03_host_cleanup.php`; container copies under `/tmp/resto-t03-*`. Host logs include `%TEMP%/resto-t03-{http-concurrency-fixed,host-http-fixed,overflow-before,overflow-after,reviewed-*}`. Normal repeatable gates above and the committed feature tests remain the repository checks.

## Review corrections and real regression proof

Two independent broad static reviews found one P2 each, not a credential leak. Both were corrected without vendor/package/migration/contract changes:

- **Bearer bigint range:** actual PostgreSQL initially returned 500 on GET/PATCH `/me` and POST `/auth/logout` for an oversized numeric bearer ID. A supported Sanctum request-token callback now validates native format and compares the normalized decimal ID to signed-bigint maximum **before lookup**, without overflowing casts. Nine real HTTP cases (three ID variants × three endpoints) now return normalized 401. Unit tests assert no token-table query. Actual PostgreSQL also accepted the valid maximum ID, its zero-prefixed form, and the native opaque secret-only format; logout still revoked that boundary token.
- **Raw URL whitespace:** the newly added regression failed before correction because leading whitespace was trimmed. The original main/discovery input is now rejected before parsing for whitespace, backslash and C0/C1 controls; leading/trailing tabs/newlines/NUL/DEL/NEL/NBSP are covered for both settings. Targeted tests turned green and the complete app suite passes 102 tests.
- All backend/app gates above and true multi-server PostgreSQL/Redis concurrency were rerun after both changes. Focused follow-up static review found **no actionable findings** in either fix. All three reviews were read-only and did not run gates/HTTP/device tests; the lead independently executed the verification above.

## Deliberately not verified / not complete

- Murad explicitly chose to **defer device QA** after the existing AVD launch failed WHPX 80070005. No admin/UAC, restart, Windows security/hypervisor adjustment, software-mode retry or later emulator interaction followed that choice.
- Flutter's 102 unit/widget tests are not a native secure-storage, real-Dio-on-Android, installed-APK restart, UI login or physical-phone proof.
- Pending same-installed-APK fixture is in `app/real-auth` at `apps/customer/integration_test/real_auth_device_test.dart`; instructions/evidence fields are in its `verification/t03-real-auth.md`. Run only when Murad explicitly resumes device testing; restore normal `lib/main.dart` afterward.
- Before merge: real local API login, same installed APK force-stop/start `/me` restoration, server logout/revocation, signed-out restart and invalid-session cleanup. External-rate-limit device scenario must use real quota, not forged responses.
- No real SMS delivery/provider, production deployment, payments, restaurant backend, iOS/Mac/Keychain, physical-device or GitHub CI proof.

**Completion boundary:** publish checked candidates as Draft PRs targeting `develop`; keep branches and T03 checkbox open. No merge/deletion/next task until the missing device acceptance is actually supplied or Murad explicitly changes the agreed completion boundary.
