# Resto.az customer app

Android/iOS only. Flutter 3.50.1 stable, Dart 3.14.0. Application ID: az.resto.customer.

## Run

From this directory (apps/customer):

```sh
flutter pub get
flutter gen-l10n
flutter analyze
flutter test
bun tool/start_mock.mjs
```

In another terminal:

```sh
bun tool/mock_smoke_test.mjs
flutter run -d emulator-5554 --dart-define=API_BASE_URL=http://10.0.2.2:4010/api/v1
```

The mock launcher runs pinned Prism 5.14.2 on loopback port 4011 and a local
prefix adapter on 4010. The adapter strips /api/v1 before forwarding to Prism;
no contract content is rewritten. Both processes stop with Ctrl+C. The default
app API_BASE_URL matches this adapter. Do not start a separate Prism on 4010.
Mock data is stateless and is not proof of backend validation or payment logic.

For the real backend, use:

```sh
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1
```

Android emulator 10.0.2.2 means the host computer. Physical phones need a suitable
HTTPS development server. Release builds reject non-HTTPS API_BASE_URL values.
Local cleartext HTTP is enabled in the debug manifest only.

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

Android Studio Device Manager: Resto_API_36 (Pixel 7 / Android 16 API 36).
Android Emulator 37.3.10 fixed the previous WHPX 80070005 error without changing
Windows security settings. NDK 28.2.13676358 and Android SDK Platform 36 are needed.

```sh
flutter test integration_test/foundation_device_test.dart -d emulator-5554
```

iOS runtime requires macOS/Xcode and has not been tested on Windows. The generated
release signing is debug-only: do not publish it. Real production signing belongs
to the release-prep task. Missing Visual Studio is irrelevant for this mobile app.

## OTP auth (separate PR; depends on foundation)

Phone entry uses +994 and nine national digits; a pasted full +994 number is
normalized without silently truncating a foreign or overlong number. OTP entry accepts six digits.
Resend is locked for 60 elapsed seconds, including time spent in the background.
Busy guards block duplicate request and verify calls. No sample OTP is hardcoded
in production logic. Prism returns contract examples and does NOT validate real
SMS codes; negative-code behavior is covered with test fakes until backend auth
is available.

Session token is written to flutter_secure_storage before displaying a signed-in
user. At launch a saved token is checked with GET /me. A 401 clears that token;
a network/server failure preserves it and shows retry/local logout options.
Login/logout storage writes are serialized. Android backup is disabled to avoid
restoring encrypted preferences without their keys. No token is logged.
Logout clears this device token only: v0 has no server revocation endpoint.
Locale stays a device preference; editing the server profile belongs to week 4.

Run the real-HTTP/mock device tests in this order (mock server must be running):

```sh
flutter drive --driver=test_driver/integration_test.dart --target=integration_test/auth_device_test.dart -d emulator-5554
flutter test integration_test/session_restart_test.dart -d emulator-5554
```

The first command signs in against Prism and saves screenshots under verification/.
The second independently seeds a mock login, creates a fresh app root, restores
/me, then logs out. Some Flutter test install/cleanup paths remove app data, so
a separate force-stop/start test below checks a real process restart without
reinstalling the APK:

```sh
flutter build apk --debug --target=integration_test/persistence_device_test.dart
adb install -r build/app/outputs/flutter-apk/app-debug.apk
adb logcat -c
adb shell am start -n az.resto.customer/.MainActivity
# Wait for RESTO_PROCESS_LOGIN_SAVED_PASS in: adb logcat -d -s flutter
adb shell am force-stop az.resto.customer
adb logcat -c
adb shell am start -n az.resto.customer/.MainActivity
# Wait for RESTO_PROCESS_RESTORE_AND_LOGOUT_PASS in: adb logcat -d -s flutter
```

Both phases passed on Android 16 with the SAME installed APK and different app
process IDs. Build/run the normal lib/main.dart app afterwards; do not distribute
a test-entrypoint APK.
Do not run these destructive session-reset tests against a production account.
Real backend integration is pending Islam's auth endpoints (absent on current
develop); iOS secure storage and runtime still require a Mac for verification.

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
flutter drive --driver=test_driver/integration_test.dart --target=integration_test/restaurant_list_device_test.dart -d emulator-5554
```

See `verification/week2-list-results.md` and `verification/restaurants-*.png` for
actual emulator evidence and limitations. Prism does NOT really search/filter or
paginate: its repeated page-1 response is detected and shown as a retry error.
Multi-page behavior is covered by test fakes until the backend is available.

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
flutter drive --driver=test_driver/integration_test.dart --target=integration_test/restaurant_detail_device_test.dart -d emulator-5554
flutter run --target=lib/main.dart -d emulator-5554
```

See `verification/week2-detail-results.md`, `verification/week2-native-android.md`
and `verification/restaurant-{detail,reviews}-az.png`. Installed Android Maps,
Maps-disabled/Waze-absent browser fallback, dialer and pregranted native GPS were
verified. Real installed Waze and iOS still need device testing. The menu route
is intentionally a Week 3 placeholder; do not confuse it with a completed menu.

## Git

One feature per app/<topic> branch from develop; PRs into develop only. Do not edit
backend/, infra/ or the owner's docs/api/openapi.yaml. Auth and design have separate
PRs. PR screenshots are under apps/customer/verification/.
