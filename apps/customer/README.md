# Resto.az customer app — week 1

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

## Git

One feature per app/<topic> branch from develop; PRs into develop only. Do not edit
backend/, infra/ or the owner's docs/api/openapi.yaml. Auth and design have separate
PRs. PR screenshots are under apps/customer/verification/.
