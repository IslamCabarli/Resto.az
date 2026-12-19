# T07 — Real restaurant discovery (2026-12-19)

## What changed

The app already used `API_BASE_URL` for both clients when the explicit debug override was absent. Run the normal entry point without `DISCOVERY_API_BASE_URL`. The T03 debug override is still available for Prism. No error/network fallback to mock data. No credentials on public calls. No change to the authentication flow.

The real seed uses `demo-azerbaijani`, not the static example `azerbaijani`. The filter sheet now includes distinct cuisine codes from loaded results and retains the selected code on empty results. The demo label is translated in Azerbaijani, English and Russian; the server receives the original code. This is not an exhaustive taxonomy endpoint. The original common choices stay available.

The backend dependency [PR #25](https://github.com/IslamCabarli/Resto.az/pull/25) added the existing public reviews GET, retrieving real newest-first pages from storage. T07 has no review submission. All five local venues have zero real reviews. Synthetic nonempty pages were verified only in an isolated PostgreSQL database. Backend source `e22e24d` passed 486 tests / 8472 assertions, Pint 125 files, strict validation, both uncached audits (after a Packagist timeout), dev-stack and 103 pre-app Flutter tests. Twelve disposable and ten primary HTTP checks included health. Only the new review migration was applied to primary; the previous data was unchanged. The order FK belongs to T08, before T13 review writes.

## Android acceptance

Read-only, cold-booted Android API 36 x86_64 AVD, Docker LOCAL PHP API on host loopback 8000, `http://10.0.2.2:8000/api/v1/` on the emulator. No mock override. No phone or hypervisor settings changed. Integration entry point: `integration_test/real_discovery_device_test.dart`. The guest fixture substitutes memory storage only for app preferences/session, not repositories or network; native launch calls pass through to the real platform launcher. A separate test key selects the second run and is removed after it. Use only on a disposable emulator with the original five demo venues and active demo discounts.

1. Build the debug APK with `flutter build apk --debug --no-pub --target-platform android-x64 -t integration_test/real_discovery_device_test.dart`. Install it once on the selected emulator. Start the launcher activity, observe test completion and the foreground map activity. Stop only the test app and start it again for Waze. Do not reinstall between phases.
2. Same test APK SHA256 `d8528a822f99b494742309399a4a9a337a26ef0dbed532c5ff393f34ac0e850d`, both runs reported all tests passed. First run: five unique venues, expected integer budgets, EN/RU/AZ list refresh, no matches → one matching venue → five, then demo cuisine + discount + ≤28.20 AZN returned two rows. Two real public API pages of size two returned different correct budgets and total five. This checks real pagination through the public client, not a 20-row UI scroll with only five venues.
3. Both runs: opened real Demo Nar Bağı detail, `(40.3667, 49.8372)`, empty review state. Google Maps received the real coordinates and `MapsActivity` resumed. Waze absent: external browser fallback passed with those coordinates; Chrome first-run activity resumed. No claim that Waze itself or a rendered route was tested.
4. Rebuilt `lib/main.dart`, installed the normal debug APK (`eefa971180c88c79d0d3336b50e52448d89b637816ffbb7b9e6611fc2d57502a`) and confirmed the customer activity resumed. This is not iOS, production, or manual visual acceptance.
