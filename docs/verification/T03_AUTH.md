# T03 auth verification — local gates and physical Android acceptance PASS

Initial local verification was recorded on host UTC+08; actual physical-phone acceptance was added on 2026-12-12 after Murad explicitly resumed QA. This is local development plus real Android evidence, not production/provider, iOS or CI acceptance. Repository completion also requires both checked PRs merged into `develop`; use actual linked PR states and the master-plan checkbox on merged develop.

[Backend PR #16](https://github.com/IslamCabarli/Resto.az/pull/16) and [app PR #17](https://github.com/IslamCabarli/Resto.az/pull/17) were initially Draft while device QA was deferred. Backend tested source is `cd1392d`; backend later commits change documentation only. Original app runtime source `8356738` is unchanged; phone-fixture/target/focus correction and its regression are tested source `68a2e8418c2ad6cd853a048a63e94d28ab1ddc0d`.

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
| App `flutter test --reporter expanded` | 103 passed; original 72 retained, including new native-fixture focus regression |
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

## Physical Android acceptance — 2026-12-12, actually executed

Murad's manual Android Studio launch again failed WHPX `80070005` (current idea.log, 15:53 host UTC+08). Read-only diagnostics showed firmware virtualization and the Windows hypervisor active; no security setting was disabled and no root cause beyond WHPX access denial was invented. Murad then selected his physical Android phone and confirmed USB. This explicitly resumes device QA and substitutes actual physical Android for the unavailable emulator.

- Samsung **SM-S9480**, **Android 16 / API 36**, **arm64-v8a**, package az.resto.customer; no private serial/account information recorded.
- Docker engine was stopped at preflight. The existing resto-dev containers/volumes were started using `up -d --no-build --pull never --wait`, without migrations/reset/key regeneration. All seven existing migrations remained Ran, including the three auth migrations in batch 2. This later service start is separate from the earlier no-restart HTTP concurrency run above.
- API 8000 and public mock 4010 returned 200. Targeted adb reverse exposes those host-loopback services to phone loopback only. Main debug URL is `http://127.0.0.1:8000/api/v1`, discovery `http://127.0.0.1:4010/api/v1`. Emulator defaults and all release/build/public-token guards stay unchanged.
- Initial phone run A **failed at login**, with two rejected attempts and no user/token. Native test binding retained the unfocused OTP field reference, so the next tester.enterText could be dropped. Fixture-only focus reset/controller-boolean assertion fixes it; a unit regression reproduces old failure and corrected behavior. It is not a production auth relaxation or a mocked HTTP result.

Passing run B used SAME installed APK SHA-256
`409b2c87daeb1fb568355253f4bfb590f4ef6bb521b82c2a03b95502d6ae5f7a`
through all phases:

| PID | Actual result |
|---:|---|
| 12782 | RESTO_T03_LOGIN_SAVED_PASS: real OTP request/wrong-code validation/local success and native secure token save |
| 13308 | RESTO_T03_RESTORE_LOGOUT_REVOKED_PASS: process-death /me restore, UI server logout, secure delete, real old-token probe 401 |
| 13579 | RESTO_T03_SIGNED_OUT_RESTART_PASS: guest/no /me, deliberately invalid fixture credential prepared |
| 13708 | RESTO_T03_INVALID_SESSION_CLEARED_PASS: real startup /me 401 clears invalid secure token |

Each marker also had the final framework All tests passed result and installed hash check. No rebuild/reinstall/uninstall/data clear occurred between these phases; only this package was force-stopped/started. No raw body/token/phone/code/profile screenshot or unrelated-app log buffer was captured/cleared.

Normal lib/main.dart was rebuilt/installed **after** phase 4, SHA-256
`cb798b2c2486ba2bcc8fdcd258b08cd2f297472474c7cccef8b0b4d4b89ea64d`,
and launched successfully as PID 14556/topResumedActivity. Package first-install time remained 16:42:37; normal-target update was 17:02:39. Normal launch is not another persistence phase or Murad's manual visual sign-off.

Guarded cleanup removed exactly **2 owned challenge rows and 1 owned guest**, with **0 tokens** remaining, after verifying local/pgsql/db/resto, role/ownership/time/count/token boundaries. Seeded admin, other data/apps, primary volumes, .env/key, host 5432 owner and shared cache/queue were preserved; quotas expire naturally. Phone app data was never wiped. Full commands, failed-run record, APK identities and explicit limits: `apps/customer/verification/t03-real-auth.md`.

## Final rerun and limits

All backend gates were rerun with explicit exit 0: **225 tests / 3587 assertions**, Pint **70 files**, strict Composer validation, uncached installed and locked audits with empty advisories/abandoned/filter/cooldown arrays, and actual dev-stack cache/queue probe. One earlier foreground launcher hit its 240-second harness deadline after 225-pass test output; it did not establish the rest of that chain. The complete separately recorded rerun, not that timeout, is final evidence. App analyze and all **103** unit/widget tests pass; original two nonfatal hit-test warnings remain unchanged.

- The four phone phases are actual native secure-storage/real-API proof, distinct from earlier unit/static/HTTP evidence.
- External real-429 device and native offline/5xx/storage-fault scenarios were not executed. Backend real quota/concurrency and deterministic app failure tests are recorded separately; no fake 429 may be used as real evidence.
- No physical keyboard typing/manual visual sign-off, real SMS delivery/provider, production deployment, payments, real restaurant backend, iOS/Mac/Keychain, installed Waze/release signing or GitHub CI proof is claimed.
- A final read-only integration/evidence review found no actionable P1/P2 findings in the seven updated documents and sanitized phase/gate records. This was static-only, not independent execution or a GitHub review.
- CI remains T04; no next task starts as part of this T03 acceptance.

**Completion boundary:** native acceptance and local gates now pass. Merge only the exact checked PR heads into `develop`, preserve both LOG entries during integration, leave `main` unchanged, and delete only verified T03 task refs after successful merge/ancestry checks.
