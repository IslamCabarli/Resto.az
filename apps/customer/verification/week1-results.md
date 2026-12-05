# Week 1 verification — 1 December 2026

Environment: Flutter 3.50.1 stable / Dart 3.14.0, Android Emulator 37.3.10,
Pixel 7 AVD running Android 16 API 36. Test data is from OpenAPI examples.

## Passed

- flutter analyze: no issues (all handwritten Dart; generated l10n excluded).
- flutter test: 30 unit/widget checks.
- Contract mock smoke: all 18 operations + invalid OTP, 19 checks total.
- foundation_device_test: secure locale persistence and AZ/EN/RU language switch.
- auth_device_test via flutter drive: actual HTTP from emulator -> prefix adapter
  -> Prism generated from the owner's unchanged OpenAPI. Phone -> OTP -> profile.
- session_restart_test: fresh app root restores GET /me and logout clears token.
- persistence_device_test: SAME installed APK, force-stop/start with different
  Android process IDs. First phase: RESTO_PROCESS_LOGIN_SAVED_PASS. Second phase:
  RESTO_PROCESS_RESTORE_AND_LOGOUT_PASS. Token survives process death; logout
  deletes it. Do not rebuild/reinstall between those phases.
- 320 x 568 layout tests in AZ/EN/RU, validation, wrong OTP (test fake), cooldown,
  duplicate request/verify guard, safe E164 paste handling, network preservation, 401 invalidation, storage
  failure and serialized login/logout.

## Evidence

- foundation-az.png
- auth-phone-az.png
- auth-otp-az.png
- auth-profile-az.png

## Not yet verified / external dependencies

- Real Laravel endpoints, real SMS, real server rate limits and OTP expiry:
  absent on develop at verification time. Prism is stateless and accepts schema-
  valid example requests; it cannot prove backend business rules.
- iOS runtime and Keychain behavior require macOS/Xcode.
- Design assets are review proposals, not Islam-approved final branding.
- Store signing, release builds and payments are later-week work, not this PR.

All test commands and mock/real base URLs are in ../README.md. Tokens, private
keys, raw HTTP bodies and phone data from real users are not included in evidence.
