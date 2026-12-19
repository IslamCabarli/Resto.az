# T09 — Mobile menu and cart (19 December 2026)

Runtime and test source: 0eec9cddf01b45ed9087540993ea456bcfd0a6ed. Based on the checked T08 develop merge. No backend, contract, pubspec or platform change.

## Behaviour

- Public menu GET uses the configured discovery API, locale and cancellation, without credential storage or mock fallback. Loading, retry, empty, unavailable and invalid-response cases are distinct. Prices use integer qəpik and the existing formatter. A discount must have both fields and match the half-up unit calculation. The display strikes out the regular price and previews the server-provided discounted unit price. An estimate is never a charge or an order.
- Riverpod keeps one in-memory cart. Browsing without a table is allowed. A resolved table may bind a browsing cart from that restaurant. Another restaurant or a conflicting table cannot merge silently. Replacing a cart asks first; cancellation preserves its notes. Scanning itself belongs to T10. No token or note is persisted by this feature.
- A cart line is keyed by dish ID and carries one note for its whole quantity. Re-adding a dish from a newer menu uses that display snapshot for the whole line. Existing lines otherwise retain their selected name and price. Removing the last unit removes its note. Guest login retains the preview. Signing out or changing accounts clears cart and table. Checkout and server validation are T12, not simulated here.

## Verification

- Flutter analyze clean, 134 tests passed. Added tests for price pairs and rounding (1005 → 905 at 10%, twice = 1810), duplicate IDs, unavailable and malformed dishes, table conflicts, cancellation/confirmation, two independent notes, locale and credential isolation, login/logout, retry and empty states. At 320 logical px, tested AZ, EN and RU at both 100% and 200% text size through menu, price strike-through, add twice, cart note and removal. ARB key sets verified; localizations regenerated.
- Android x86_64 API 36 emulator, LOCAL five-venue catalog via http://10.0.2.2:8000/api/v1, guest memory storage. Built with `flutter build apk --debug --no-pub --target-platform android-x64 -t integration_test/real_menu_device_test.dart`. Observed four categories, 28 dishes, three distinct first-dish translations, main dish 1251 → 1001, two units, note through back/reopen and removal to empty. Both discount and menu markers, then “All tests passed”. Test APK SHA-256 caaeb3f6abca0f2cb1d5a9d42435660a7243e85b4ca9469290ae1ba1e06448ab. Rebuilt, reinstalled and resumed the normal `lib/main.dart` APK (69c102207bff0ea71cff3c29f00b39d07a04d4aff1812bb8e9d68646b79edf50). Demo discounts are time-limited; the discount marker requires an active offer.
- Backend regression: 649 tests / 9,122 assertions, Pint 138 files, strict validation. The first locked audit timed out reaching Packagist (curl 28); both uncached audits were repeated successfully on unchanged source, then the real dev-stack probe passed. Environment files unchanged.
- Static self-review, not independent review or visual approval. No physical QR scan, iOS run, checkout, coupons or payments in T09. PR checks and exact merge recorded on GitHub.
