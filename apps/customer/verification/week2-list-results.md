# Week 2 — restaurant list verification

Branch: `app/restaurant-list`. PR target: **develop only**. Depends on foundation
PR #6 and OTP PR #7; those commits are included pending their review. No merge into
main or develop was performed. Backend, infra and OpenAPI were not edited.

## Implemented

- Public GET `restaurants` with `q` (400ms debounce), integer-qepik minimum/maximum
  budget, the contract example cuisine codes `azerbaijani`/`grill`, `has_discount`,
  sort, `page` and `per_page=20`. No cuisine-discovery endpoint was invented.
- AZN input accepts dot/comma and at most two fractional digits. Parsing uses
  integer arithmetic only; inverted/invalid ranges are rejected.
- Cards show the returned name, image/fallback, rating, review count, server's
  average budget and discount marker. Distance is shown only with opted-in location.
- Optional foreground, one-shot location lookup. Never requested at startup,
  persisted or logged. Disabled/denied/permanently-denied/timeout states allow
  browsing without location. Near me selects the documented `sort=distance`.
  Turning location off removes lat/lng and distance sort. Filter apply preserves
  coordinates resolved while the sheet was open; untouched sorting also keeps the
  concurrent nearby-first choice, while explicit sort edits are respected. Reset
  search ignores a late location result rather than sending its coordinates.
- Explicit load-more pagination, duplicate-request guard, ID deduplication, empty
  page termination, preserved cards with page-error retry, pull-to-refresh, empty
  and initial error states. Filter/locale changes cancel stale requests and reset
  page 1; a late old page cannot overwrite the new result set. Advancing pages
  that overlap entirely are deduplicated without hiding later unique results.
- Main Android manifest declares Internet permission for release as well as debug.
- Money/rating display follows the active locale; `formatMoney(3500)` without a
  locale remains `35.00 ₼`. Only integer arithmetic is used for monetary units.
- AZ/EN/RU Flutter strings and iOS permission rationale resources. iOS OS prompts
  follow the device's app language, not the Flutter in-app language override.

## Actually run (Windows / Flutter 3.50.1, Dart 3.14.0)

- `flutter analyze`: no issues.
- `flutter test`: **59 tests pass**, including the existing OTP/foundation tests.
  New cases cover exact contract queries/public headers, integer money, malformed
  payloads, 400ms debounce, filter validation, paging/deduplication/retry/races,
  locale refetch, optional location denial, 320px width and 1.4 text scale in all
  three languages. Eight late-review regressions additionally cover the location/
  filter race (with and without an explicit sort edit), a sort applied before
  the GPS result, late GPS after reset,
  fully overlapping advancing pages, and all four sort labels at 320px/200% text
  in AZ/EN/RU. Menu-row and selected-label bounds are checked for clipping.
- Existing `bun tool/mock_smoke_test.mjs`: **19 checks pass**.
- Android 16 API 36 / Resto_API_36 emulator:
  `flutter drive --driver=test_driver/integration_test.dart --target=integration_test/restaurant_list_device_test.dart -d emulator-5554`
  passed. It uses real HTTP to the local Prism mock through `/api/v1`, types a
  search, applies 20.50–50.00 AZN/cuisine/discount filters, and checks repeat-page
  protection. Screenshots are actual Flutter emulator captures:
  `restaurants-list-az.png`, `restaurants-filters-az.png`,
  `restaurants-page-error-az.png`. They are **not generated design mockups**.

## Important limitations — not claimed as complete

- Prism is stateless. It returns one sample Dolma House card and `total=42` regardless
  of search/filters, and returns `meta.page=1` even when asked for page 2. The client
  deliberately displays a retry error rather than append the same restaurant
  forever. Successful multi-page filtering is exercised by deterministic test
  fakes, NOT proved against a real server. Live integration awaits backend work.
- The example CDN photo is not guaranteed to resolve; a visible neutral icon\n  remains both before the first decoded frame and after an image error.
- Native foreground location was additionally verified on the same Android 16
  emulator using pregranted location permissions and an injected Baku GPS fix.
  `RESTO_NATIVE_PHASE_4_LOCATION_PASS` was observed. The reusable probe is supplied
  by the separate detail PR. An initial network-provider timeout led to using
  Android’s native location manager; no Google location-accuracy/crowdsourcing
  opt-in is required. Four additional plugin-fake tests cover settings, permission
  rejection/permanent denial, disabled services and timeout. The OS permission
  dialog choice and iOS location are not yet verified; no background permission exists.
- iOS build/runtime needs Mac/Xcode and was not tested. With this Flutter-generated
  Swift Package Manager project, use `BYPASS_PERMISSION_LOCATION_ALWAYS=1 flutter
  build ios` (per geolocator documentation) for foreground-only plugin compilation.
- Restaurant details and menu remain named placeholders on this branch. Detail is
  a separate Week 2 PR; menu implementation is Week 3 and is not added here.

## Repeat locally

In `apps/customer`, start `bun tool/start_mock.mjs` and leave it running. In another
terminal run `flutter run -d emulator-5554`. No account is required. Press the
filter icon, enter minimum/maximum AZN, choose a cuisine/discount switch and Apply.
The mock only validates request/response shape; it does not filter real restaurants.
