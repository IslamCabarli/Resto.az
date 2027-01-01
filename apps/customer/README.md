# Resto.az customer app

Android/iOS only. Flutter 3.50.1 stable, Dart 3.14.0. Application ID: az.resto.customer.

## T03 acceptance

[App PR #17](https://github.com/IslamCabarli/Resto.az/pull/17) depends on [backend PR #16](https://github.com/IslamCabarli/Resto.az/pull/16); both target `develop`. They were initially published as Draft while device QA was deferred. Murad resumed QA on his physical Android phone on 2026-12-12. Native acceptance now passes; task completion also requires both checked PRs to be merged (see their actual GitHub states and the master plan on merged develop).

**Physical Samsung SM-S9480 / Android 16 API 36: PASS.** Real LOCAL API login, secure-storage restoration after process death, server logout/old-token 401, signed-out restart and invalid-session cleanup passed on the SAME installed APK. Normal `lib/main.dart` was restored afterward. Local analyze is clean and **103 tests** pass, including the native-fixture focus regression. Unit/static review and actual phone results are distinct; full evidence and limits are in [verification/t03-real-auth.md](verification/t03-real-auth.md).

## Run — T07 real discovery

Start the LOCAL Docker backend as documented in the [root README](../../README.md). Apply pending migrations on the intended local development database. Use the fictional demo seeder on a clean LOCAL setup, not as a reset. Verify health on host port 8000. From this directory (apps/customer), use your current emulator ID from `flutter devices`:

```sh
flutter pub get --enforce-lockfile
flutter gen-l10n
flutter analyze --no-pub
flutter test --no-pub
flutter run -d emulator-5562 --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1
```

Omit DISCOVERY_API_BASE_URL for real list, detail and review reads. Pass the API URL explicitly, even in debug. Use a fresh build to change compile-time defines. See [Android and API evidence](verification/t07-real-discovery.md).

### Optional: debug mock discovery only

```sh
bun tool/start_mock.mjs
```

In another terminal:

```sh
bun tool/mock_smoke_test.mjs
# T03: REAL auth; public restaurant discovery MOCK (DEVELOPMENT-ONLY).
flutter run -d emulator-5554 \
  --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1 \
  --dart-define=DISCOVERY_API_BASE_URL=http://10.0.2.2:4010/api/v1
```

The mock launcher runs pinned Prism 5.14.2 on loopback port 4011 and a local
prefix adapter on 4010. The adapter strips /api/v1 before forwarding to Prism;
no contract content is rewritten. Both processes stop with Ctrl+C. Do not start
a separate Prism on 4010. Mock data is stateless and is not proof of backend
validation, live restaurant behavior or payment logic. The real auth backend must
be started separately by the backend owner; Prism is used only for public discovery
in the T03 command above.

`API_BASE_URL` is required. Example for the Android emulator:
`http://10.0.2.2:8000/api/v1`. Without `DISCOVERY_API_BASE_URL`, discovery uses that
same main URL, with no automatic fallback after a network/server error. The
optional discovery override is explicit and **debug-only**. Profile and release
reject it even with HTTPS. Release also rejects non-HTTPS main API URLs.

Discovery list/detail/reviews use a separate public Dio/API provider. It never
reads secure token storage and strips Authorization/cookie headers even if a
caller accidentally requests authenticated access. Current AZ/EN/RU
Accept-Language headers still apply. No auth interceptor, token or cookie state is
shared with the public client. OTP, /me and logout always use the main API.

Android emulator 10.0.2.2 means the host computer. A physical phone can use a
suitable HTTPS development server, or DEBUG-only local USB transport: target the
confirmed device with `adb -s "$ANDROID_SERIAL" reverse tcp:8000 tcp:8000`,
then build with `--dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1`.
Do not set the discovery override for a real run. Only mock mode needs the
additional 4010 reverse and explicit mock URL. Keep host listeners loopback-only.
Both settings require strict absolute HTTP(S) URLs without user info, query or
fragment. Cleartext is debug-manifest-only; release still requires HTTPS.

## Foundation

- Riverpod state, named go_router routes, Dio with timeouts, current language and
  optional secure Bearer token. Relative API paths preserve the /api/v1 prefix.
- AppError maps contract code/errors/status to localized UI messages; no raw
  server errors, tokens, phone numbers or response bodies are logged.
- ARB and flutter_localizations for az/en/ru. Language is saved in device secure
  storage. Material UI delegates are used to match Flutter 3.50 widgets.
- Integer-only formatMoney(int minor); final order totals must come from server.
- lib/core: api, config, router, theme, l10n, storage, utils.
- lib/features/<feature>: data/domain/presentation as each feature is introduced.
- Named placeholder routes do not claim to implement later-week features.

Package versions checked against pub.dev before installation: flutter_riverpod
3.5.0, go_router 18.1.5, dio 5.11.1, flutter_secure_storage 11.2.0, intl 0.20.3.
flutter_localizations and integration_test come from the Flutter SDK.

## Device verification

Historical Week 1/2 verification used Resto_API_36 (Pixel 7 / Android 16 API 36)
and an earlier WHPX workaround; those mock results are not T03 proof. The latest
Android Studio launch again failed WHPX80070005. Murad then explicitly selected
physical-phone QA via USB. T03 passed on Samsung SM-S9480, Android 16/API 36,
arm64; no Windows/admin/restart/SDK change or emulator retry was used. NDK
28.2.13676358 and Android SDK Platform 36 were already installed. The legacy
foundation command below is reference only, not part of the passing T03 run.

```sh
flutter test integration_test/foundation_device_test.dart -d emulator-5554
```

iOS runtime requires macOS/Xcode and has not been tested on Windows. The generated
release signing is debug-only: do not publish it. Real production signing belongs
to the release-prep task. Missing Visual Studio is irrelevant for this mobile app.

## T03 — real OTP auth, public mock discovery

Phone entry uses +994 and nine national digits; a pasted full +994 number is
normalized without silently truncating a foreign or overlong number. OTP entry
accepts six digits. Resend remains locked for 60 elapsed seconds, including time
spent in the background. Busy guards prevent duplicate request/verify/logout
calls. No OTP is hardcoded in production app logic.

Auth uses the main backend's POST `auth/otp/request`, POST `auth/otp/verify`,
GET `me`, and token-authenticated POST `auth/logout` (no request body). Login
retains the top-level token/user response, while /me retains the data wrapper.
Nullable user name, role and locale semantics are unchanged. Existing localized
errors handle backend 422 `genericValidationException`, 401 `unauthenticated`,
and 429 `rate_limited`; raw server messages are never rendered.

The local backend fixture uses six-digit `123456` **LOCAL ONLY** (five-minute
expiry, at most five verification attempts, OTP requests limited to three per ten
minutes for BOTH phone and IP). These are backend policies, not new client-side
quota rules. No actual SMS provider is present. Do not consume local request
quota by repeatedly running device fixtures. Unit/widget tests use adapters/fakes
and do not prove real backend auth, rate limits, expiry or SMS behavior.

Session tokens are written to flutter_secure_storage before displaying a signed-in
user. At launch a saved token is checked with GET /me. A 401 clears that token;
a transient network/server failure preserves it and allows retry. Logout calls
the server FIRST and deletes the secure local token only after success, or after
401 confirms it is already invalid. Network/5xx failures retain the session/token
and show the existing localized error, never a false successful logout. Secure
deletion failure is surfaced and is retryable, including a subsequent server 401.
Restoration, acceptance and the whole revoke/delete operation are serialized;
a delayed logout cannot send or delete a later login's token. Android backup is
disabled to avoid restoring encrypted preferences without their keys. No token,
phone or raw HTTP body is logged. Locale remains a device preference.

### Real-device verification — physical USB acceptance PASS

The passing run used four distinct PIDs and one installed fixture APK hash,
with no rebuild/reinstall/uninstall/data clear between phases. It asserted real
main auth responses and native secure storage; only public discovery used Prism.
An initial failed run revealed a test-fixture focus problem (not an accepted
login); its correction is reproduced by a dedicated regression test. No phone,
OTP, token, raw body or profile screenshot was logged. Normal lib/main.dart is
installed again, not the test entrypoint.

`integration_test/real_auth_device_test.dart` remains explicitly opt-in and LOCAL
only. Intentional reruns require a signed-out test installation and a new run ID;
never wipe active credentials or loop until quotas are exhausted. The optional
externalRateLimit scenario requires externally prepared REAL quota, not a fake
429. It and native outage/5xx failure injection were not run. Exact APK hashes,
PIDs, commands, final gates and limits are in
[verification/t03-real-auth.md](verification/t03-real-auth.md).

The older `auth_device_test.dart`, `session_restart_test.dart` and
`persistence_device_test.dart` are **legacy Prism fixtures**, not T03 real-auth
proof. Their historical observations are in `verification/week1-results.md`.
If intentionally rerunning them, explicitly set
`--dart-define=API_BASE_URL=http://10.0.2.2:4010/api/v1`; never let their mock-only
assumptions/reset logic hit the new real default. A fresh app-root/container test
is not process-restart evidence. Restore normal `lib/main.dart` afterwards and
never distribute a test-entrypoint APK. iOS Keychain/runtime still requires a Mac.

## Week 2 — restaurant discovery

Home now calls public `GET /restaurants`: 400ms debounced search, AZN budget
inputs (integer qepik in the API), cuisine/offer filters, optional location, sort,
load-more pagination, pull-to-refresh and localized loading/empty/error states.
The two cuisine chips use the contract's example codes; a complete cuisine catalog
needs an agreed contract rather than an invented endpoint.

`geolocator` 14.1.2 was checked on pub.dev before adding it. Location is requested
only after **Near me**, used once in foreground, held in memory only, and can be
turned off. Near me selects distance sorting; filter apply preserves a concurrent
location result, and search reset ignores late GPS results. Advancing overlapping
pages are deduplicated without hiding the next page. Sort controls support 200%
text at 320px. Normal browsing never needs permission. Android uses its native
location manager without requiring Google’s location-accuracy sharing opt-in.
No background access is used.
iOS permission rationale is localized in az/en/ru; SPM builds must use
`BYPASS_PERMISSION_LOCATION_ALWAYS=1 flutter build ios` for foreground-only mode.
Mac/Xcode runtime verification is still pending.

```sh
flutter drive --driver=test_driver/integration_test.dart --target=integration_test/restaurant_list_device_test.dart -d emulator-5554 \
  --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1 \
  --dart-define=DISCOVERY_API_BASE_URL=http://10.0.2.2:4010/api/v1
```

See `verification/week2-list-results.md` and `verification/restaurants-*.png` for
actual emulator evidence and limitations. Prism does NOT really search/filter or
paginate: its repeated page-1 response is detected and shown as a retry error.
T07 also checks separate pages against real HTTP with per_page=2.

### Restaurant detail (separate Week 2 PR)

Tap a restaurant for its public details, address/phone, menu route and up to five
reviews from the first review page. Reviews have independent loading/error/retry
states. Phone opens the dialer; Google Maps/Waze first try a native app link and
then an external browser. Directions use the restaurant coordinates and never
request the user’s location. Missing contact/coordinates disable the action.

`url_launcher` 6.3.3 was checked on pub.dev. Android 11+ queries are declared.
The main Android manifest includes Internet permission for release too; cleartext
API access is still debug-only and release API configuration requires HTTPS.

```sh
flutter drive --driver=test_driver/integration_test.dart --target=integration_test/restaurant_detail_device_test.dart -d emulator-5554 \
  --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1 \
  --dart-define=DISCOVERY_API_BASE_URL=http://10.0.2.2:4010/api/v1
flutter run --target=lib/main.dart -d emulator-5554 \
  --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1 \
  --dart-define=DISCOVERY_API_BASE_URL=http://10.0.2.2:4010/api/v1
```

See `verification/week2-detail-results.md`, `verification/week2-native-android.md`
and `verification/restaurant-{detail,reviews}-az.png`. Installed Android Maps,
Maps-disabled/Waze-absent browser fallback, dialer and pregranted native GPS were
verified. Real installed Waze and iOS still need device testing. The menu route now opens the T09 restaurant menu.

## T09 — Menu and cart

From a restaurant, tap **View menu**. Switch categories, change quantities, then
open the cart from the menu or the restaurant list. A cart holds one restaurant
and at most one resolved table. Without a QR it is a browsing preview only.
A different restaurant requires confirmation before existing notes and lines
are replaced. The per-dish note is shared by all units of that line. Cart
state is in memory only. Prices are estimates, not orders or payment requests.
See [T09 verification](verification/t09-menu-cart.md).

## T10 — Scan a table

Tap the QR icon beside the language picker or on the menu/cart screen. Allow
camera access and aim at a Resto table code. On denial you can retry or browse
without the camera. A successful scan opens the restaurant menu with the table
number. A conflicting cart requires confirmation before it is cleared.

Use `--dart-define=QR_HOST=qr.example` with your approved host. No default; see [P01 builds](../../docs/release/README.md).
The QR is an HTTPS link with path `/t/<token>`. The app does not open that URL;
it sends only the token to the configured discovery API's table resolver.
Debug builds also offer manual entry of a raw test token. Never publish a real
QR, token, request query or screenshot containing one. See [Android evidence](verification/t10-qr-scan.md).

## T12 — Checkout and order status

Scan the table before checkout. From the cart choose Checkout and sign in if
prompted. Review the notes and estimated amounts; optionally select one active
coupon. After confirmation the receipt shows the server's frozen prices and
final total. A created order is **not paid**. The app checks its status every
five seconds while active, skipping slow requests and stopping at a terminal
status. During an ordinary background check, you can open the cancellation
prompt, but final confirmation waits for the server. Tapping Pay waits for
the current check and opens only the payment sheet if the same order is still
unpaid with the same table and total. It never submits a payment automatically.
A failed check, leaving the screen or pausing discards the pending choice.
An uncertain submission is never retried automatically: check with the
restaurant before submitting again. See [Android evidence](verification/t12-checkout.md).

## T13 — Profile, history and reviews

Sign in and open Profile to change your public name or language, sign out,
or open My orders. Select a served order to leave a 1–5 rating and optional
public comment. After publication open the venue to see its refreshed reviews.
The profile uses GET /me/loyalty for coupon progress. If unavailable, it
shows a localized error with retry rather than a simulated count. The backend
counter is scheduled for T14. See [Android evidence](verification/t13-reviews-profile.md).

## Git

One feature per app/<topic> branch from develop; PRs into develop only. Do not edit
backend/, infra/ or the owner's docs/api/openapi.yaml. Auth and design have separate
PRs. PR screenshots are under apps/customer/verification/.
