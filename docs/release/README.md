# Resto customer · T24 release preparation

**Not a release.** The Android application ID and iOS bundle identifier remain az.resto.customer. The customer display name is Resto in all three locales. Resto Kitchen is a separate app. Do not upload the debug APK or use its certificate for distribution. This checkout has no release credentials.

- [App icon](icon-512.png) · original forest, cream and apricot fork monogram. Native rasters plus the 512 px store master can be regenerated from the repository root with `uv run --no-project --with pillow python docs/release/render_icon.py` (developer tooling only).
- [Listing drafts and nine screenshot links](listing.md) · [Privacy notice drafts and review gates](privacy.md). Review each language with the owner. The screenshots use local fictional data and do not show QR contents, credentials, phone numbers or real orders. Confirm store-specific requirements and capture new screenshots on approved final builds. No iOS screenshot is claimed.

## Local checks · 2026-12-19

Source e7fce52a6f43c0d00270a7dcf67a28126270e62d. Android API 36 x86_64, ordinary lib/main.dart, no mock override. The debug APK SHA-256 was 32a68dfbf8607b77193e975f8535d70e967b05ce0d47c256f92d046b76190e27. Android packaging metadata confirms Resto, az.resto.customer, version 1.0.0+1. Installed on a dedicated read-only/no-snapshot emulator, verified cold splash and normal startup, AZ/EN/RU guest discovery, menu and cart with the local backend, including an English and Russian relaunch. Each localized cart showed 27.01 minus 2.50 = 24.51 AZN (estimate only). Nine distinct 1080×2160 captures inspected. No account login, payment, order submission, webcam or physical phone. Temporary display size reset and emulator stopped. Earlier API 36 instance left alone. Android debug badge hidden for capture; that does not change the build mode.

- Verified expected failure of :app:preReleaseBuild with no upload configuration. No real key used. An initial capture during the activity transition had no resumed activity yet; the subsequent cold-start capture showed the branded launch screen. No claim about other Android versions.
- Native XML, storyboard, plist, iOS catalog dimensions (18 PNGs, opaque app icons), seven Android PNG sizes, locale names and screenshot references checked. No Mac or iOS build used in this verification.
- Enforced Flutter locks, generation for both apps, analysis and customer 229, kitchen 18, shared 4 tests passed. Backend 801 tests / 11273 assertions, Pint 182, strict validation, fresh installed and locked audits and dev-stack checks passed. No API, identifier, version, dependency or server changes.

## Owner gates before a release build

1. Complete [T22 external acceptance](../../infra/README.md) and verify an approved HTTPS API and stable QR origin. No fallback to LOCAL or discovery mocks. Real SMS remains unavailable. Payment simulation is debug-only; do not claim working live wallet payments or promise the full ordering flow in a release build.
2. Confirm distribution channel, application identity, version name and unused increasing build number. The current project version is not the T25 Git tag. Obtain explicit approval for signing. Have the owner create or choose the correct upload key outside Git on a trusted build machine. Use two separate encrypted backups and verify a recovery copy. Store credentials in a password manager. Never send a key, password or properties file to chat or CI logs.
3. Only in an authorized build process, point RESTO_UPLOAD_PROPERTIES to a restricted, absolute Java properties file outside the repository. The keys are storeFile (absolute keystore path outside the repository), storePassword, keyAlias and keyPassword. On Windows use forward slashes or properly escaped paths. Do not set the variable during routine testing. Disable build scans, configuration caching and verbose logging for signing. Restrict build storage and remove temporary secret files after use. Gradle refuses missing configuration and conventional debug key names. Verify the certificate against an independently recorded owner fingerprint; filenames are not proof of identity.
4. After the above gates, from apps/customer, supply only approved non-secret URLs, QR host and version values. These commands have **not** been run for release:

~~~sh
flutter build appbundle --release --no-pub --build-name="${VERSION:?}" --build-number="${BUILD:?}" --dart-define="API_BASE_URL=${STAGING_API:?}" --dart-define="QR_HOST=${QR_HOST:?}"
flutter build apk --release --no-pub --build-name="${VERSION:?}" --build-number="${BUILD:?}" --dart-define="API_BASE_URL=${STAGING_API:?}" --dart-define="QR_HOST=${QR_HOST:?}"
~~~

STAGING_API must be the full HTTPS base ending in /api/v1; QR_HOST is a bare approved hostname or IP. Verify APK and AAB signatures and package metadata with Android/JDK tooling, record SHA-256 digests and test the signed APK on a designated device against staging. Do not uninstall another build, overwrite existing phone data or bypass signature conflicts. Obtain separate approval before store submission. iOS requires a Mac, Apple account, provisioning and device testing. T25 and any main merge/tag remain gated.
