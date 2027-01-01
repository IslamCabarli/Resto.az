# Resto customer · T24 / P12 release preparation

**Not a release.** The Android application ID and iOS bundle identifier remain az.resto.customer. The customer display name is Resto in all three locales. Resto Kitchen is a separate app. Do not upload the debug APK or use its certificate for distribution. This checkout has no release credentials.

- [App icon](icon-512.png) · original forest, cream and apricot fork monogram. Native rasters plus the 512 px store master can be regenerated from the repository root with `uv run --no-project --with pillow python docs/release/render_icon.py` (developer tooling only).
- [Listing drafts and nine screenshot links](listing.md) · [Privacy notice drafts and review gates](privacy.md). Review each language with the owner. The screenshots use local fictional data and do not show QR contents, credentials, phone numbers or real orders. Confirm store-specific requirements and capture new screenshots on approved final builds. No iOS screenshot is claimed.

## In-app access to notices

On the phone sign-in page and in Profile (guest and signed in), open both notices before release. The links target the HTTPS origin of API_BASE_URL, not a discovery override: /privacy and /terms with #az, #en or #ru. The app requests an external handler only on tap, without session headers or form data. HTTP-only local builds show the unavailable-link message instead. Verify each locale on both platforms and confirm public access, approved text and a separate working external account-deletion channel. Opening a page does not establish consent or legal approval.

## P12 · Customer release preflight (no signing)

From the checkout root, with no RESTO_UPLOAD_PROPERTIES set and dependencies already resolved:

~~~sh
python -B tools/check_release.py
python -B tools/test_check_release.py
# Only after checking the owner’s highest previously used code across all tracks:
python -B tools/check_release.py --previous-code "${PREVIOUS_CODE:?}"
(cd apps/customer/android && ./gradlew :app:verifyReleasePolicy --offline --no-configuration-cache)
(cd apps/customer/android && ./gradlew :app:assembleRelease :app:bundleRelease --dry-run --offline --no-configuration-cache)
~~~

Use Python 3.10+ (or uv run --no-project python) and gradlew.bat on Windows. The script reads public inputs only. It checks the customer manifest, version wiring, iOS plist and Xcode project references, localized camera/location text, the 19 required AppIcon slots including opaque 1024 marketing art, store icon, nine screenshot links and the draft /privacy URL. It does not check a live URL, SDK compatibility, permission presentation, signed entitlements or store account history.

Version rule: set apps/customer/pubspec.yaml to MAJOR.MINOR.PATCH+BUILD. Increase MAJOR for incompatible changes, MINOR for features or PATCH for fixes. BUILD is the canonical positive Android versionCode (at most 2100000000); use a new, strictly increasing number for each new distribution candidate, including internal tracks. Zero as PREVIOUS_CODE means a verified first release only. Record the reserved code privately before building. Never reuse a rejected/uploaded code or guess the highest code. Keep versionName and BUILD identical for the AAB and matching universal APK produced from one commit; do not use ABI-split APK codes for this procedure. The current source value is not proof of availability. Set VERSION and BUILD below from that exact checked pubspec, not independent overrides.

The Flutter Gradle plugin supplies the optimized Android and Flutter embedding rules. The release gate requires minification, resource shrinking, these rule inputs and a non-debuggable release. No app-wide keep, ignorewarnings or blanket dontwarn workaround. A dry run must include verifyReleasePolicy, preReleaseBuild, minifyReleaseWithR8, assembleRelease and bundleRelease; SKIPPED means dependency graph only. Inspect actual release builds for R8 diagnostics, missing_rules.txt if present and a nonempty build/app/outputs/mapping/release/mapping.txt. Review missing types individually; fix precise dependencies or narrow reflection rules before accepting. Archive each mapping privately with its artifact digest and commit before another build changes it. R8 does not obfuscate Dart or hide embedded secrets.

**Local evidence (2026-12-26):** static checks and negative fixtures passed, including reused versionCode rejection. Offline release policy passed; disabling shrinking failed the policy. Without upload configuration preReleaseBuild refused to proceed. The dry-run APK and bundle graph included R8. This does not mean R8 compiled or a release artifact exists. There was no key, live staging, release emulator flow, physical-device test or iOS build.

## P06 · Table links and store fallback

The scanner, incoming links, and private PDF export must use the same bare **QR_HOST**. Only canonical HTTPS /t/<token> links are accepted. The app passes a one-use token to the existing public tables/resolve lookup without putting it into navigation paths. The same cart confirmation applies. The browser fallback does not look up a table, transfer the token to a store or automatically continue after installation. Scan again in the installed app. Do not submit actual table URLs to link checkers, logs, analytics or issue trackers.

1. Use an approved DNS name with trusted HTTPS and serve the root paths below without authentication or redirects. The current single-host gateway expects QR_HOST = STAGING_HOST; omit QR_BASE_URL or set it to exactly https://<QR_HOST>. The legacy origin alone is not sufficient to serve association documents. QR scanning with a trusted IP is separate from verified OS links; do not promise domain association on the IP pilot. Leave signing and store values empty until approved.
2. Android: build with --dart-define=QR_HOST as below. The merged manifest claims only HTTPS on that host under /t/. On the server, ANDROID_PACKAGE_ID must match the installed app (az.resto.customer); ANDROID_SIGNING_SHA256 is the **public** certificate fingerprint, 32 colon-separated hexadecimal pairs. For Play distribution use the app signing certificate, not the upload key or a debug certificate. Check /.well-known/assetlinks.json and the signed app's actual fingerprint, then verify normal browser dispatch on a device. No private signing key belongs on this server.
3. iOS: set IOS_BUNDLE_ID to the customer's bundle ID and IOS_TEAM_ID to the verified application identifier prefix. Confirm that the approved provisioning profile uses this prefix. Check /.well-known/apple-app-site-association (no extension). On an authorized Mac enable Associated Domains for Runner, merge ios/Runner/Links.entitlements.example into the active entitlements, set CODE_SIGN_ENTITLEMENTS and RESTO_QR_HOST in Xcode, and rebuild with the identical Flutter QR_HOST. Inspect the signed entitlement and test on a real device. The template is not linked into unsigned builds.
4. Supply only canonical HTTPS listings: PLAY_STORE_URL on play.google.com/store/apps/details?id=<package> and APP_STORE_URL on apps.apple.com with an app ID. Missing or invalid URLs hide their buttons. Missing association values give 404 independently on each platform. Verify /t/ with a synthetic token and check the public association responses for 200 JSON, correct identity, host and no redirects after an approved deployment. Rebuild caches and restart workers when settings change.
5. **A host change requires reprinting and replacing every QR card.** Verify the new certificate, association, app build and table resolution first. Re-run tables:qr-pdf for each approved restaurant; previously issued PDFs still encode the old origin even though the table records did not rotate. Keep all exports private.

Local acceptance: the ordinary x64 debug app on an isolated API 36 emulator received package-targeted HTTPS VIEW intents for two synthetic tables (5 cold, 6 warm). Both reached the localized menu with the correct number through a disposable PostgreSQL/Redis backend. A different host did not match. This verifies app handling, **not** public domain verification, real store availability, iOS execution or physical printing.

## P05 · Legal and account deletion gates

Root paths /privacy and /terms (not /api/v1) are static, trilingual **internal drafts**. Review backend/resources/views/legal.blade.php alongside [the notice](privacy.md). No site or public URL is live. Before inviting users, counsel must approve both documents and fill all outstanding identity, contact, retention, backup, processor, dispute and regional requirements. Provide a verified external deletion-request channel and publish the reviewed URLs at the approved HTTPS host before store submission.

Customer self-service: Profile → Delete account → confirm. This revokes all bearer tokens, clears identity, reset and challenge data, review text and order notes in the active database. It preserves ratings, order lines, amounts, payment and reward ledgers under an internal ID. This is pseudonymous retention, **not** erasure of all historic data. A new login with the same number starts fresh. Deletion is not a refund. Resolve in-service orders and pending payments first; escalate stuck payments and staff/admin offboarding to an authorized operator, never edit ledger status by hand. Reconcile deletions before restoring backups; archive, queue and third-party retention require separate validation.

## P03 · Wallet previews (customer only)

The default is **off**. The existing debug sandbox flow is independent. Only backend order status can show payment success, never an acknowledgement or a button tap. No wallet sheet, token handling, live SDK configuration or charging is enabled. See [provider requirements](../payments/PROVIDER_CHECKLIST.md).

For an artwork preview only, append these flags to the customer build commands below. Use **one** flag per name, and the approved public merchant identifier for the platform. Do not pass private keys or API credentials.

- Android: `--dart-define=WALLET_PAY_ENABLED=true --dart-define=GOOGLE_PAY_MERCHANT_ID="$GOOGLE_PAY_MERCHANT_ID"`. The app overrides the pay_android library's default manifest metadata (com.google.android.gms.wallet.api.enabled) using the same build definitions. Omitted, disabled or missing ID means no native registration. Check the merged manifest again after Flutter/Gradle/pay changes. The artwork uses TEST mode only; the ID is a configuration slot, not provider approval.
- iOS: `--dart-define=WALLET_PAY_ENABLED=true --dart-define=APPLE_PAY_MERCHANT_ID="$APPLE_PAY_MERCHANT_ID"`. Requires the merchant. prefix. The template `apps/customer/ios/Runner/Wallet.entitlements.example` is deliberately not connected to the target. On an authorized Mac, create the merchant ID with the Apple team, enable Apple Pay on the correct app ID, merge the template into the approved Runner entitlements and set CODE_SIGN_ENTITLEMENTS. Set RESTO_APPLE_MERCHANT_ID in the approved Xcode build configuration to the **same** public ID (Dart defines do not automatically populate Xcode settings). Regenerate provisioning profiles, review the signed entitlements, and test on eligible hardware. Keep certificates and private keys external. No iOS build or Apple account verification on Windows.

Omit the flags to revert and rebuild. Even when set, previews are inert. Use the provider's actual documentation and security review before implementing a real integration.

## P01 · Environment-specific builds

Use the commands below from the repository root (Bash). A Flutter build embeds public settings; changing the server environment alone does **not** change an installed app. Never use a secret, token, signing property or webhook credential in a define. There is no implicit API/QR host. Missing API configuration is an error; missing QR_HOST rejects scans. The customer consumes API_BASE_URL and QR_HOST, the kitchen consumes API_BASE_URL, REVERB_URL, REVERB_APP_KEY and optionally REVERB_ORIGIN. Without socket settings, kitchen uses authenticated REST reconciliation. Keep DISCOVERY_API_BASE_URL unset outside explicit debug mock tests.

~~~bash
# Use a separate shell per environment. Set only public values.
build_pair() {
  (cd apps/customer && flutter build apk "$1" --no-pub \
    --dart-define="API_BASE_URL=${API:?}/api/v1" --dart-define="QR_HOST=${QR_HOST:?}") &&
  (cd apps/restaurant && flutter build apk "$1" --no-pub \
    --dart-define="API_BASE_URL=${API:?}/api/v1" --dart-define="REVERB_URL=${SOCKET:?}" \
    --dart-define="REVERB_APP_KEY=${PUBLIC_KEY:?}" --dart-define="REVERB_ORIGIN=${ORIGIN:?}")
}

# LOCAL Android emulator. Set LOCAL_QR_HOST, PUBLIC_KEY and LOCAL_ORIGIN first.
API=http://10.0.2.2:8000 QR_HOST=${LOCAL_QR_HOST:?} SOCKET=ws://10.0.2.2:8080 ORIGIN=${LOCAL_ORIGIN:?} build_pair --debug
# Staging: approved dedicated IP or DNS with trusted TLS. Use the staging public key.
API=https://${STAGING_HOST:?} QR_HOST=${STAGING_HOST:?} SOCKET=wss://${STAGING_HOST:?} ORIGIN=https://${STAGING_HOST:?} build_pair --debug
# Production: only after the signing, service, legal and distribution gates below.
API=https://${API_HOST:?} QR_HOST=${PRODUCTION_QR_HOST:?} SOCKET=wss://${WS_HOST:?} ORIGIN=https://${WS_HOST:?} build_pair --release
~~~

Set PUBLIC_KEY to that environment's public Reverb app key before each command. For LOCAL use the origin matching the server allowlist. When testing via USB, reverse only the approved ports and substitute the device loopback address. An unsigned kitchen build is not distributable; verify separate Android signing identities first. No production build was signed here.

**Server:** use backend/.env.example for LOCAL only. For staging follow infra/README.md and its dedicated private template (not production). For production copy the key inventory in infra/.env.production.example to a private server-only file; fill required keys and omit unused optional settings rather than overriding defaults with empty strings. Supply only deployment values for the active stack; optional unused framework transports such as AWS/SQS are not required. Keep network listeners private. Set QR_HOST on the server to match the customer and regenerate cards after changing it. Do not enable SPA guards or wildcard browser origins. A native app needs no CORS grant.

Use fresh per-environment config caches. Before accepting traffic or starting workers run **php artisan config:check** with APP_ENV=production. The same checks run at production app boot, including the resolved PostgreSQL/Redis, HTTPS, QR and Reverb settings. The check never tests credentials, connectivity or provider availability. Invalid cached values require removing that deployment's config cache before rebuilding it. Never move a config cache between environments or commit it. Follow the VPS, signing and device gates independently.

## Current screenshots · P21 · 2026-12-27

The nine [listing captures](listing.md) now come from customer source 46a9a92624eca51a82bfe64f341271312e01a12e, ordinary lib/main.dart, Android API 36 x86_64 debug build, SHA-256 f453014d3766b347729be4d93a4ab4d21006262443eff4d3c2552a6caf26dd24. A read-only emulator used an isolated LOCAL Laravel demo with all 20 migrations. No mock or media edits. AZ, EN and RU each show discovery, main courses and a two-item guest cart (2701 − 250 = 2451 qəpik estimate). [P21 checks and limits](../design/ALIGNMENT.md). These replace the older captures below; retake on approved release builds before submission.

## Historical local checks · 2026-12-19

Source e7fce52a6f43c0d00270a7dcf67a28126270e62d. Android API 36 x86_64, ordinary lib/main.dart, no mock override. The debug APK SHA-256 was 32a68dfbf8607b77193e975f8535d70e967b05ce0d47c256f92d046b76190e27. Android packaging metadata confirms Resto, az.resto.customer, version 1.0.0+1. Installed on a dedicated read-only/no-snapshot emulator, verified cold splash and normal startup, AZ/EN/RU guest discovery, menu and cart with the local backend, including an English and Russian relaunch. Each localized cart showed 27.01 minus 2.50 = 24.51 AZN (estimate only). Nine distinct 1080×2160 captures inspected. No account login, payment, order submission, webcam or physical phone. Temporary display size reset and emulator stopped. Earlier API 36 instance left alone. Android debug badge hidden for capture; that does not change the build mode.

- Verified expected failure of :app:preReleaseBuild with no upload configuration. No real key used. An initial capture during the activity transition had no resumed activity yet; the subsequent cold-start capture showed the branded launch screen. No claim about other Android versions.
- Native XML, storyboard, plist, iOS catalog dimensions (18 PNGs, opaque app icons), seven Android PNG sizes, locale names and screenshot references checked. No Mac or iOS build used in this verification.
- Enforced Flutter locks, generation for both apps, analysis and customer 229, kitchen 18, shared 4 tests passed. Backend 801 tests / 11273 assertions, Pint 182, strict validation, fresh installed and locked audits and dev-stack checks passed. No API, identifier, version, dependency or server changes.

## Owner gates before a release build

1. Complete [T22 external acceptance](../../infra/README.md) and verify an approved HTTPS API and stable QR origin. No fallback to LOCAL or discovery mocks. Real SMS remains unavailable. Payment simulation is debug-only; do not claim working live wallet payments or promise the full ordering flow in a release build.
2. Confirm distribution channel, application identity, version name and unused increasing build number. A build number is not a Git tag. Obtain explicit approval for signing. Have the owner create or choose the correct upload key outside Git on a trusted build machine. Use two separate encrypted backups and verify a recovery copy. Store credentials in a password manager. Never send a key, password or properties file to chat or CI logs.
3. Only in an authorized build process, point RESTO_UPLOAD_PROPERTIES to a restricted, absolute Java properties file outside the repository. The keys are storeFile (absolute keystore path outside the repository), storePassword, keyAlias and keyPassword. On Windows use forward slashes or properly escaped paths. Do not set the variable during routine testing. Disable build scans, configuration caching and verbose logging for signing. Restrict build storage and remove temporary secret files after use. Gradle refuses missing configuration and conventional debug key names. Verify the certificate against an independently recorded owner fingerprint; filenames are not proof of identity.
4. After the above gates, from apps/customer, supply only approved non-secret URLs, QR host and version values. These commands have **not** been run for release:

~~~sh
flutter build appbundle --release --no-pub --build-name="${VERSION:?}" --build-number="${BUILD:?}" --dart-define="API_BASE_URL=${STAGING_API:?}" --dart-define="QR_HOST=${QR_HOST:?}"
flutter build apk --release --no-pub --build-name="${VERSION:?}" --build-number="${BUILD:?}" --dart-define="API_BASE_URL=${STAGING_API:?}" --dart-define="QR_HOST=${QR_HOST:?}"
~~~

STAGING_API must be the full HTTPS base ending in /api/v1; QR_HOST is a bare approved hostname or IP. Verify APK and AAB signatures and package metadata with Android/JDK tooling, record SHA-256 digests and test the signed APK on a designated device against staging. Do not uninstall another build, overwrite existing phone data or bypass signature conflicts. Obtain separate approval before store submission. iOS requires a Mac, Apple account, provisioning and device testing. P01–P14 supersede T25. Any main merge or tag requires separate authorization.

### Signed acceptance still required (owner only)

- APK: use the Android SDK's apksigner verify --verbose --print-certs and aapt dump badging. Match the SHA-256 signing fingerprint to the owner's approved certificate and verify ID, version and ABI. AAB: use jarsigner -verify -verbose -certs and keytool -printcert -jarfile; use approved bundletool to validate the bundle and inspect its base manifest. Verify the upload signature separately from Play's delivery certificate. Reject debug certificates, unexpected exported components, cleartext or signing mismatches. Record hashes and pass/fail, not keys or raw command output.
- Use a dedicated, compatible, authorized Android emulator without existing conflicting installs, with an approved HTTPS staging API, published test menu, valid QR origin, authorized test account, working **non-LOCAL** OTP delivery and active kitchen staff. Use adb -s DEVICE install -r on the signed universal APK only after authorization. Do not uninstall, wipe or force downgrade. If the runtime/ABI is incompatible, leave emulator acceptance open and arrange a supported device test. Do not switch to debug or use the LOCAL OTP shortcut as evidence.
- Cold launch in all three locales; deny and restore location and camera; scan a synthetic table QR; browse, filter, add an item and authenticate; verify server totals, coupon and a single order. Use an approved sandbox-only payment driver and the authorized test harness for settlement (no debug simulation UI in release). Confirm the kitchen receives exactly one order, reconnects, and progresses it to served. Verify receipt, review, history, logout and restart. Check wrong-host links, stale login and network interruptions; compare ledger counts without copying personal data. Record OS, ABI, version, commit, anonymized result and timestamp. Repeat on approved physical hardware. A signed smoke run is blocked until the account, endpoint and delivery gates above exist.
- iOS: on a Mac validate actual target membership, privacy manifests, provisioning, icon catalog compilation, Apple team, app links and permission prompts on device. Windows static inspection is not Xcode validation. Publish the legally approved HTTPS /privacy URL, listing and replacement store captures only after separate authorization.
