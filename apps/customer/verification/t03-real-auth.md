# T03 — real auth: physical Android acceptance PASS

## Scope and completion boundary

Murad explicitly resumed device QA on 2026-12-12, selected his physical Android
phone after Android Studio reproduced the Resto_API_36 WHPX `80070005` failure,
and confirmed the USB connection. This supersedes the earlier USER-DEFERRED
state for T03 phone QA only. No emulator retry, Windows security/hypervisor
change, administrator elevation, restart, SDK/dependency update or data wipe was
used for this phone run.

[Backend PR #16](https://github.com/IslamCabarli/Resto.az/pull/16) and
[app PR #17](https://github.com/IslamCabarli/Resto.az/pull/17) target `develop`.
Native acceptance is **PASS**. Repository completion additionally requires both
checked PRs to be merged; use the master-plan checkbox on merged `develop` and
actual GitHub PR states, not a prepared candidate's checkbox, for that status.
CI belongs to T04; these are local gates and actual phone observations, not CI.

- App tested source: `68a2e8418c2ad6cd853a048a63e94d28ab1ddc0d`.
- Backend HTTP source: `cd1392d8c2c09f4a5b256b99f52d0e1f3bcfb98f`; backend
  publication head `b6c4e3b` adds documentation only. No backend source changed
  during this phone acceptance.
- Flutter 3.50.1 / Dart 3.14.0; package `az.resto.customer`, versionCode 1,
  minSdk 24, targetSdk 36. Device: Samsung **SM-S9480**, Android **16 / API 36**,
  **arm64-v8a**, physical USB device. Device serial/private account data omitted.
- Real LOCAL Laravel API, PostgreSQL/PostGIS and Redis; public restaurant
  list/detail/reviews remain **Prism MOCK**, explicitly, until T07.
- SMS remains a local redacted event only. No real SMS provider/delivery,
  production account or production backend was used or proved.

## Local-only configuration and transport

The emulator default remains `http://10.0.2.2:8000/api/v1`. For this physical
phone, explicit DEBUG definitions used `http://127.0.0.1:8000/api/v1` for auth
and `http://127.0.0.1:4010/api/v1` for public discovery, with targeted `adb reverse`
on those two ports. Both host listeners stay loopback-only; no LAN/public API,
firewall exception or TLS/release guard relaxation was introduced.

The opt-in fixture accepts only debug mode, RUN_REAL_AUTH=true, a nonempty run
ID, HTTP main host 10.0.2.2 or 127.0.0.1, exact main port 8000 and /api/v1/.
Discovery must have the SAME host, HTTP port 4010 and exact /api/v1/. AppConfig
still rejects malformed raw URLs/user info/query/fragment and enforces actual
build-mode guards. No production app logic or dependency changed for USB QA.

Discovery uses separate public Dio/API providers with no token-storage read or
shared auth interceptor/cookie state. Credential headers are stripped even for
an accidental authenticated=true request. Locale stays AZ/EN/RU. Missing public
override uses main; failures do not fall back silently. Non-debug builds reject
the override and release main URLs require HTTPS.

## Initial failed run and fixture correction

The first intentional run `t03-usb-20261212-a` is **FAILED**, not persistence
proof. APK SHA-256 was
`5a1a287d61248165339bac3f649d4283fdb0c605f6dd7e987f9b976687203024`;
PID 6731 timed out at `login`. One actual OTP request and two rejected verify
attempts were observed; no user/token was created. A hash comparison, reported
as a boolean only, confirmed the server challenge matched its local code.
No raw code, phone, token, HTTP body or profile screenshot was logged.

The native integration binding does not register the test keyboard's
clearClient callback. After production UI unfocused the OTP field, the test
binding retained its focusedEditable reference. WidgetTester.showKeyboard
short-circuited for that same EditableTextState, and the second injected text
was dropped. The correction is fixture-only: reset focusedEditable before each
entry, pump, and assert controller equality as a BOOLEAN before submit. It does
not bypass auth, enter a token, alter a response, or relax backend validation.

`test/real_auth_fixture_test.dart` reproduces the old dropped second entry with
an unregistered test input and proves the helper applies it correctly. It uses
the same material_ui field type as production. Targeted regression, full
analyze, and all **103** unit/widget tests pass. The first draft of this new unit
fixture used Flutter's different TextFormField type; that test-construction
error was corrected before the successful native run.

Only after diagnosing the failed run was a new intentional run B built and
installed with `-r`, without clearing app data. Failed run A had no active
session/phase completion. The passing four-phase run below never replaces its
APK between phases.

## Actual SAME-installed-APK run B

Run ID: `t03-usb-20261212-b`.
Fixture SHA-256 on host AND installed base.apk at every phase:

`409b2c87daeb1fb568355253f4bfb590f4ef6bb521b82c2a03b95502d6ae5f7a`

Initial package installation: 2026-12-12 16:42:37, host UTC+08.
Run-B update: 16:57:10. The same first-install/update identity remained during
all four phases. No flutter run/test/drive, rebuild, reinstall, uninstall,
clear-data or secure-store reset occurred between these phases. Only this
package was force-stopped/restarted. Other phone apps/log buffers were not
cleared. Observations were filtered to the new package PID and sanitized
milestones/test-result lines, with no screenshots or raw private log dumps.

| Phase | PID | Observed actual assertions | Marker / result |
|---|---:|---|---|
| 1 | 12782 | Real request 204, wrong-code localized validation, then valid LOCAL login; one request/two verifies, no /me; secure token saved | RESTO_T03_LOGIN_SAVED_PASS + All tests passed |
| 2 | 13308 | Token survives process death; one real /me, no OTP/verify; UI server-first logout; secure token deleted; separate MAIN-only old-token probe gets 401 | RESTO_T03_RESTORE_LOGOUT_REVOKED_PASS + All tests passed |
| 3 | 13579 | Next process remains guest, no /me/OTP; deliberately invalid test credential seeded for next startup | RESTO_T03_SIGNED_OUT_RESTART_PASS + All tests passed |
| 4 | 13708 | Actual startup /me rejects the deliberately invalid credential; secure storage cleared; guest/no error | RESTO_T03_INVALID_SESSION_CLEARED_PASS + All tests passed |

Each marker was accepted only with the framework's final successful test result,
a distinct process ID and matching installed APK hash. A prepared fixture,
unit container reconstruction or fresh reinstall is not counted as this proof.

## Reproduction, only for an intentional LOCAL run

Do not rerun a completed run ID or repeatedly consume quotas. Confirm a
signed-out test installation; sign out any active session through the app.
Never silently erase an active credential. Local OTP expires in five minutes,
allows at most five attempts, and request quotas are 3/600 seconds per phone
AND IP. No global cache/queue clear is a valid preparation step.

From apps/customer, with the confirmed device selected:

```sh
export ANDROID_SERIAL='<confirmed-usb-device>'
adb -s "$ANDROID_SERIAL" reverse tcp:8000 tcp:8000
adb -s "$ANDROID_SERIAL" reverse tcp:4010 tcp:4010
flutter build apk --debug --no-pub --target-platform android-arm64 \
  --target=integration_test/real_auth_device_test.dart \
  --dart-define=RUN_REAL_AUTH=true \
  --dart-define=REAL_AUTH_RUN_ID='<new-intentional-run-id>' \
  --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1 \
  --dart-define=DISCOVERY_API_BASE_URL=http://127.0.0.1:4010/api/v1
adb -s "$ANDROID_SERIAL" install -r build/app/outputs/flutter-apk/app-debug.apk
adb -s "$ANDROID_SERIAL" shell am start -W -n az.resto.customer/.MainActivity
```

Wait for the exact phase marker AND final successful test result before the next
force-stop/start. Check new PID and SAME installed APK hash. Do not dump tokens,
request/response bodies, storage or other apps' logcat. Do not clear logcat.
After phase 4, restore normal lib/main.dart. Never distribute a test-entrypoint
APK. Emulator execution is not necessary for the physical-phone evidence above.

## Normal application restored and cleanup

After all four passing phases, normal `lib/main.dart` was built with the same
explicit USB URLs and installed with `-r`; only then was the test APK replaced.
Normal APK SHA-256:
`cb798b2c2486ba2bcc8fdcd258b08cd2f297472474c7cccef8b0b4d4b89ea64d`.
It launched COLD successfully as PID **14556**, and Android reported
az.resto.customer/.MainActivity as topResumedActivity. Normal-package update
was 17:02:39; first-install time remained unchanged. This is normal-target
launch evidence, not a new fixture phase or manual visual review by Murad.
USB/reverse, the local API and discovery mock must remain available for these
debug URLs; unplugging USB is not a production/offline deployment.

Backend preflight established the fixture user/challenges did not pre-exist.
After acceptance the guarded cleanup removed exactly **2 owned challenge rows
and 1 owned guest**, with **0 tokens** left. It required LOCAL/pgsql/db/resto,
guest role, null name/restaurant, zero tokens, expected challenge count/attempts
and the run time boundary. Seeded admin, unrelated rows/apps/volumes, .env/key,
host 5432 owner and shared cache/queue were preserved. Quota keys expire normally.
Phone app data was never wiped; test-only phase metadata is harmless and is not
read by the normal application.

## Final local gates and honest limits

- App: flutter analyze clean, **103 tests** (72 original + 31 added), fixture
  regression included. Two existing nonfatal priceAsc hit-test warnings remain
  at restaurant_list_regression_test.dart:77,121; no suppression.
- Backend: **225 tests / 3,587 assertions**, Pint **70 files**, strict Composer
  validation, both uncached installed/locked audits with zero advisories and
  abandoned packages, no filters/ignores; dev-stack probe passes actual
  PostgreSQL 16.4 / PostGIS 3.4.3 / Redis PONG / Predis / cache / queue.
- One foreground backend gate launcher initially reached its 240-second
  harness deadline after test output showed all 225 passed; it did NOT establish
  subsequent gates. A separate complete rerun recorded explicit exit 0 for
  tests, Pint, validation, both audits and stack probe. Only that complete run is
  used as final gate evidence.
- Earlier backend concurrency/range/provider-guard HTTP proof is detailed in
  docs/verification/T03_AUTH.md; it is not relabeled as phone execution.
- No external-429 device scenario or offline/5xx/storage-failure native fault
  injection was run. Backend real quota/concurrency checks and deterministic
  app unit/widget failure coverage remain separate. The optional
  externalRateLimit fixture must use a REAL externally exhausted quota, never
  a fake response; it is not required to reproduce the four phases above.
- Final read-only integration/evidence review found no actionable P1/P2 findings.
  It checked the documents and sanitized phase/gate records only; it did not
  independently execute tests, HTTP, builds or device commands.
- No physical keyboard typing test, manual visual sign-off by Murad, iOS/Mac/
  Keychain, real SMS, production/provider, payments, real restaurant backend,
  installed Waze, release signing/build or GitHub CI proof is claimed.
