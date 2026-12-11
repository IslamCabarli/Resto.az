# T03 — app real auth / development-only mock discovery

## Scope and status

App worktree: `Resto-t03-app`, branch `app/real-auth`, base `f1516f0`.
Flutter `3.50.1` / Dart `3.14.0`, SDK `C:/flutter/bin/flutter.bat`.
Application ID remains `az.resto.customer`.

- [ ] **T03 overall completion — remains UNCHECKED pending later actual device proof.**

**Actual emulator/device QA: NOT RUN — USER-DEFERRED.** The user explicitly
deferred device testing after the existing AVD failed with WHPX80070005 (failure
reported by the lead/user, not reproduced by this app worker). Do not start or
interact with the emulator, build/install a device APK, or run device/persistence
fixtures under the current authorization. Only source work, analyze/unit tests
and fixture preparation may continue. The fixture being ready and unit tests
passing are NOT real-device or same-installed-APK persistence evidence.

The app worker has not started or contacted the backend, Prism or emulator, and
has consumed no live OTP quota. HTTP/backend integration remains with the lead;
no result from that separate work is claimed here. The lead must replace the
pending evidence below with actual observations when device QA is later
explicitly resumed. Historical Week 1/2 Prism evidence must not be relabeled as
T03 real auth.

T03 deliberately keeps restaurant list/detail/reviews MOCK. T07 removes the
explicit discovery override; do not switch restaurant endpoints to real now.
No backend, contract, application ID, QR/business rules, money representations,
root README/MASTER/guides, or dependencies were changed by the app worker.
The lead separately appends the required three-line root LOG entry.

## Published candidate / review

[App Draft PR #17](https://github.com/IslamCabarli/Resto.az/pull/17) depends on [backend Draft PR #16](https://github.com/IslamCabarli/Resto.az/pull/16); both target `develop`, neither is merged. Tested app code snapshot: `8356738`; later publication/review handoff changes are documentation-only.

The broad app review found one P2: trimming raw URLs accepted surrounding whitespace. The added regression reproduced red, then raw whitespace/C0/C1 validation before parsing made both settings green. The lead independently reran analyze and all 102 tests. Focused follow-up found no actionable findings in this fix or the backend bigint-guard fix; all reviews were static, with no independent test/HTTP/device execution. This does not change the user-deferred device gate.

## Configuration and security

- Main `API_BASE_URL` defaults to `http://10.0.2.2:8000/api/v1` (real backend).
- Optional `DISCOVERY_API_BASE_URL=http://10.0.2.2:4010/api/v1` is an explicit
  DEVELOPMENT-ONLY/debug-only override. Missing/empty define uses the main URL;
  no network/server error silently falls back to a mock or different origin.
- Profile/release modes reject any supplied discovery override, even HTTPS.
  Release still requires HTTPS for the main URL. Strict URL validation rejects
  missing hosts, user info (including empty `@`), query/fragment, backslashes,
  all raw whitespace (including leading/trailing), C0/C1 controls and invalid
  ports before parsing. API prefixes remain.
- Separate `publicDioProvider` / `publicApiClientProvider` serve discovery, with
  no token-storage reads or shared auth interceptors/options/cookie state.
  Credential headers are stripped case-insensitively, even if a caller requests
  `authenticated: true`. Repositories still explicitly use `authenticated: false`.
  Current Accept-Language remains az/en/ru for both clients.
- Auth preserves top-level token/user at verify and the /me data wrapper, including
  nullable user name and existing role/locale semantics. Logout is authenticated
  POST `auth/logout` without a body, to the main URL only.
- Logout revokes FIRST, then deletes secure storage on success/401. Network/5xx
  preserve token/current state and surface existing localized errors. A secure
  deletion failure is surfaced, not hidden; retry can receive 401 then delete.
  Restoration, acceptance and the entire logout operation are serialized;
  duplicate in-flight logouts share one operation. Delayed server/deletion work
  cannot send or remove a later accepted token.
- Initial /me 401 clears invalid credentials; transient errors preserve them.
  No token/phone/raw bodies are logged. Existing localized profile busy/error
  UI is reused without production widget or ARB changes.

## Local unit/static verification

Use process-only PATH adjustment if Git Bash cannot resolve Windows WHERE:

```sh
export PATH="$PATH:/c/Windows/System32"
cd apps/customer
/c/flutter/bin/flutter.bat analyze
/c/flutter/bin/flutter.bat test
```

Final local results (SDK above, in this worktree):

- `flutter analyze`: **PASS, no issues found** (includes the new device fixture's
  static analysis; no emulator/backend execution).
- `flutter test --reporter expanded`: **PASS, 102 unit/widget tests**. All 72
  pre-existing tests remain; 30 new test cases were added. The only runtime warnings
  are the existing nonfatal hit-test warnings for `sort-option-priceAsc` at
  `test/restaurant_list_regression_test.dart:77` and `:121`; they were not hidden
  or changed. No auth/token/body output was logged.
- Worker source `git diff --check`: **PASS**. The app worker changed only
  announced app files; the lead added the separate root LOG publication entry
  and committed/pushed this Draft. No SDK/global PATH/dependency changes.
  No merge; actual device acceptance remains pending.

These results do not establish actual backend, device secure storage, SMS, real
OTP expiry/limits or successful release/profile builds.

Coverage added/retained:

- POST logout path, main origin, no body, auth header presence without printing
  its value; 204 and already-invalid 401 cleanup.
- Network/500/503 logout retention, retry, and new-container restoration; secure
  read/delete failures, including server-revoked/secure-delete-failed retry.
- Initial and retried /me transient/401 behavior; persisted-token restore;
  storage-write failure; delayed accept/server/delete interleavings and duplicate
  logout/OTP guards. Initial/retry 401 cannot erase a later queued login.
- Backend genericValidationException/unauthenticated/rate_limited envelopes and
  existing localized status-based error messages in AZ/EN/RU. Cooldown stays 60s.
- Default/explicit main vs discovery URLs, /api/v1 prefix, invalid URLs, profile
  and release guards through the same validator in VM tests, no error fallback.
- Public list/detail/reviews never read token storage or send Authorization or
  cookies, including an accidental authenticated=true request and mixed-case
  credential headers; active locale changes remain current.
- Existing auth/foundation/restaurant/widget/money tests remain, including the
  earlier 401/59/72-test-era regressions. Profile failure/busy/retry tests reuse
  the existing UI; no claim of real secure-storage or backend behavior is made.

## Future real-device prerequisites — NOT RUN / USER-DEFERRED

The procedure below is preparation for a later explicitly approved QA run, NOT
an instruction to operate any device now. T03 stays unchecked until later proof.
Do not use a fresh install or unit container restoration as persistence evidence.

1. Use a disposable Android emulator/account and the local backend only. Do not
   use a production account. This fixture is opt-in and refuses other main URLs.
2. Backend owner must finish/start real auth on host port 8000. Local backend OTP
   is fixed `123456` **LOCAL ONLY**, expires in five minutes, at most five verify
   attempts, and request limit three per ten minutes for BOTH phone and IP. No
   actual SMS provider exists. App cooldown is still 60s, not an invented quota.
3. Per the lead update, the development mock is already running on host 4010
   (Prism behind prefix adapter on 4011). Leave it untouched; no start/restart or
   other mock operation is needed from the app worker. Never mock auth responses
   in the future real-device fixture; service lifecycle remains with the lead.
4. Prepare a signed-out disposable installation before the FIRST phase. Sign out
   through the app if an active real session exists; do not silently erase it and
   claim revocation. If test data must be cleared, do that only during explicit
   initial preparation, NEVER between persistence phases.
5. Choose one unique `REAL_AUTH_RUN_ID` per intentional run. It namespaces the
   secure phase marker. Keep it and the SAME built APK unchanged across phases.
   A new run needs intentional preparation and consumes another request quota.
6. The fixture uses `+994501234567`, sends one OTP request, one invalid verify
   attempt (`000000`), and one valid LOCAL verify. It does not loop requests or
   tests until a quota is exhausted. Do not run legacy Prism auth fixtures with
   the new real default.

### Future only: build/install ONCE, then restart the SAME APK

**DEFERRED — DO NOT EXECUTE NOW.** Commands below are a prepared future procedure,
not observed execution or current authorization. After the user explicitly
resumes device QA, run from apps/customer with the existing SDK/emulator; do not
update dependencies/SDK/global PATH.

```sh
flutter build apk --debug --target=integration_test/real_auth_device_test.dart \
  --dart-define=RUN_REAL_AUTH=true \
  --dart-define=REAL_AUTH_RUN_ID=t03-run-001 \
  --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1 \
  --dart-define=DISCOVERY_API_BASE_URL=http://10.0.2.2:4010/api/v1
adb install -r build/app/outputs/flutter-apk/app-debug.apk
adb logcat -c
adb shell am start -n az.resto.customer/.MainActivity
adb shell pidof az.resto.customer
# Observe sanitized flutter milestone; do not dump HTTP traffic/storage.
adb logcat -d -s flutter
```

Wait for each PASS marker before moving on. Between phases run ONLY:

```sh
adb shell am force-stop az.resto.customer
adb logcat -c
adb shell am start -n az.resto.customer/.MainActivity
adb shell pidof az.resto.customer
adb logcat -d -s flutter
```

Do not run flutter test/drive/run, rebuild, reinstall, uninstall or clear data
between phases. Those actions can remove app data or replace the process under
test and are NOT evidence of persistence. Record different process IDs and the
same installed package/APK for each phase.

| Phase | What the same fixture actually asserts | Required marker | Observed |
| --- | --- | --- | --- |
| 1 | Actual request + invalid OTP localized 422 + valid LOCAL login; secure token saved, not printed; one request/two verifies | `RESTO_T03_LOGIN_SAVED_PASS` | NOT YET RUN |
| 2 | Saved token survives process death; actual /me restores without OTP; UI logout deletes only after real server response; separate MAIN-only probe of old snapshot must return 401 | `RESTO_T03_RESTORE_LOGOUT_REVOKED_PASS` | NOT YET RUN |
| 3 | Next process is a guest with no /me call; seed deliberately invalid test credential for next restart (not a real API token) | `RESTO_T03_SIGNED_OUT_RESTART_PASS` | NOT YET RUN |
| 4 | Actual startup /me rejects invalid credential and secure token is cleared | `RESTO_T03_INVALID_SESSION_CLEARED_PASS` | NOT YET RUN |

The fixture performs no screenshots. Only sanitized markers/counts/path checks
are used: never copy tokens, Authorization values, raw request/response bodies or
phone/profile screens into logs or evidence. A completed run refuses to silently
start another login. Failures leave the phase unchanged for honest diagnosis;
restarting after a partially completed failed phase may require intentional test
preparation rather than pretending it passed.

### Future external real 429 device check — NOT RUN / USER-DEFERRED

After the persistence run, the backend owner/lead prepares the REAL phone/IP quota
externally on the local server. Do not add a fake adapter/interceptor that turns a
response into 429. The fixture's `externalRateLimit` scenario makes exactly ONE
actual request and expects the existing localized rate-limit UI; no verify call.
Do not run it without confirmed exhausted quota, or it could succeed instead and
consume a request. Let the backend owner account for both phone and IP limits.

Build with the same real/mixed defines above, plus a new run ID and:

```sh
--dart-define=REAL_AUTH_SCENARIO=externalRateLimit
```

Run only on a signed-out disposable app. Expected sanitized marker:
`RESTO_T03_EXTERNAL_RATE_LIMIT_PASS`. **Observed: NOT YET RUN.** This separate
scenario is not part of the four persistence phases and must not replace them.

### Future manual device outage checks — NOT RUN / USER-DEFERRED

Lead can temporarily stop/block the local backend after a real sign-in, press
logout, and verify the localized error and retained session; restore the backend
and retry for successful revocation. Also restart with a saved token while the
backend is unavailable, confirm /me retry presentation without deleting it, then
restore service and retry. Do not use fake auth responses as device evidence.
500/503 and secure-plugin delete failures are currently deterministic unit/widget
coverage, not device fault-injection claims. OTP expiry/attempt limits and both
quota buckets require backend-owner evidence, not client mocks. iOS remains
unverified on Windows.

## Evidence to fill by lead — device items NOT RUN / USER-DEFERRED

Overall T03 remains unchecked. Device, real secure-storage and process-persistence
claims remain unverified until later actual observations; lead-owned HTTP/backend
checks alone do not complete these device items.

- Backend revision/local environment and confirmed LOCAL-only OTP configuration:
  **NOT YET RUN**.
- APK/package identity, build defines, initial app-data preparation: **NOT YET RUN**.
- Process IDs and four phase markers: **NOT YET RUN**.
- Server revocation 401 probe and startup-invalid-token cleanup: **NOT YET RUN**.
- External real rate-limit result and safe quota preparation: **NOT YET RUN**.
- Manual offline logout/restore behavior: **NOT YET RUN**.
- Restore normal lib/main.dart build afterwards (same explicit real-main/public-
  mock discovery defines); never distribute the test-entrypoint APK.
