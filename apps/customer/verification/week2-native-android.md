# Week 2 — native Android evidence

Device: Resto_API_36, Android 16 API 36, Android Emulator 37.3.10.
Flutter 3.50.1 / Dart 3.14.0. Local Prism example coordinates and phone only.

## Observed results

The standalone test APK was built from `integration_test/native_capabilities_probe.dart`.
The same installed APK was force-stopped/restarted between phases. Each phase
asserts the production `RestaurantLinks` / `DeviceLocationService` result. The host
also inspected `adb shell dumpsys activity activities` after external launches.

| Phase | Condition | Flutter marker | Actual resumed activity |
| --- | --- | --- | --- |
| 0 | Google Maps installed/enabled | `RESTO_NATIVE_PHASE_0_PASS` | `com.google.android.apps.maps/com.google.android.maps.MapsActivity` |
| 1 | Maps temporarily disabled for emulator user 0 | `RESTO_NATIVE_PHASE_1_PASS` | `com.android.chrome/org.chromium.chrome.browser.firstrun.FirstRunActivity` |
| 2 | Waze not installed | `RESTO_NATIVE_PHASE_2_PASS` | Chrome FirstRunActivity |
| 3 | Phone example from the contract | `RESTO_NATIVE_PHASE_3_PASS` | `com.google.android.dialer/com.android.dialer.main.impl.MainActivity` |
| 4 | Foreground permission pregranted; Baku GPS injected | `RESTO_NATIVE_PHASE_4_LOCATION_PASS` | Customer app; returned coordinates within 0.1° of the injected point |

Phase 0 asserts only `externalNonBrowserApplication` was needed. Phases 1/2 assert
that failed non-browser launch was followed by successful `externalApplication`.
Phase 3 opens the dialer; **no call was placed** and no CALL_PHONE permission exists.
Maps was re-enabled in a shell EXIT trap after phase 1; the enabled package was
checked afterwards. Google crowdsourced location-accuracy sharing was NOT enabled.

## Location fix discovered during verification

The initial low-accuracy fused lookup timed out with this emulator's network
provider disabled. A high-accuracy fused lookup then requested Google’s optional
location-accuracy sharing. That opt-in was declined. The final implementation uses
`AndroidSettings(forceLocationManager: true)` for a single foreground native
lookup, high accuracy, a 15-second timeout and no background notification/service.
With pregranted permissions and an injected GPS fix, the final phase passed in
about six seconds. There is no dependency on Google crowdsourcing consent.

## Reproduce on a disposable emulator only

Do not run session-reset/probe fixtures against a personal production account.
Prerequisites: local mock running, Maps installed with links enabled, Waze absent,
Chrome/dialer installed, device location enabled. The probe stores only its test
phase in secure storage and deletes that key after successful phase 4.

```sh
flutter build apk --debug --target=integration_test/native_capabilities_probe.dart
adb install -r build/app/outputs/flutter-apk/app-debug.apk
# Phase 0
adb logcat -c
adb shell am start -n az.resto.customer/.MainActivity
adb logcat -d -s flutter
adb shell dumpsys activity activities
# Wait for the PASS marker before continuing each phase.
```

For each next phase, force-stop the customer app and restart the SAME APK. Before
phase 1 temporarily run `adb shell pm disable-user --user 0 com.google.android.apps.maps`.
Always restore it with `adb shell pm enable --user 0 com.google.android.apps.maps`,
including on failure. Phase 2 requires no Waze installation. Phase 3 needs no
telephony action after the dialer opens — never press Call.

Before phase 4 grant test foreground permissions:

```sh
adb shell am force-stop az.resto.customer
adb shell pm grant az.resto.customer android.permission.ACCESS_COARSE_LOCATION
adb shell pm grant az.resto.customer android.permission.ACCESS_FINE_LOCATION
adb logcat -c
adb shell am start -n az.resto.customer/.MainActivity
# Send while the position request is active; repeat after 2 seconds if needed.
adb emu geo fix 49.8920 40.3777
adb logcat -d -s flutter
```

Afterwards restore the normal app, not the test-entrypoint APK:

```sh
flutter build apk --debug --target=lib/main.dart
adb install -r build/app/outputs/flutter-apk/app-debug.apk
adb shell pm revoke az.resto.customer android.permission.ACCESS_FINE_LOCATION
adb shell pm revoke az.resto.customer android.permission.ACCESS_COARSE_LOCATION
adb shell am force-stop az.resto.customer
adb shell am start -n az.resto.customer/.MainActivity
```

## Limits

- The pregranted-location case verifies the native plugin, not user choice in the
  OS permission dialog. Denied/disabled/permanent-denial/timeout cases are covered
  by deterministic unit/widget tests. iOS needs separate device verification.
- Chrome's first-run screen means browser launching is verified, not web route
  rendering. No Chrome agreement or Google accuracy-sharing opt-in was accepted.
- Installed Waze behavior is unit-tested via the launcher interface, not verified
  with a real Waze installation. No external APK was sideloaded.
- This does not verify a real backend, SMS service, live restaurant data or payment.
