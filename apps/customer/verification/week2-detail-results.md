# Week 2 — restaurant detail verification

Branch: `app/restaurant-detail`. PR base: **develop only**. Review/merge dependency:
foundation #6 → OTP #7 → restaurant list #10 → this detail PR. This branch started
at develop and includes the pending app branches; no unreviewed PR was merged into
develop/main. Backend, infra and OpenAPI remain unchanged.

## Implemented

- Public GET `restaurants/{id}` and `restaurants/{id}/reviews?page=1` with the
  existing data envelopes; no Bearer token is sent to these public endpoints.
- Cover photo with visible first-frame/error fallback, name, rating, cuisines,
  server average budget, address, phone, offer marker and menu route.
- Independent review loading/error/retry/empty states: a review failure never hides
  the restaurant or disables its contact actions. The returned first review page
  is sorted by created_at descending and at most five items are displayed.
- Safe `tel:` links open the dialer, not a direct call. Only a normalized
  optional-plus/digit phone number is accepted; USSD and arbitrary URLs are rejected.
- Google Maps and Waze use the specified HTTPS direction URLs, only the restaurant
  coordinates, and url_launcher 6.3.3 (checked on pub.dev). Native non-browser app
  launch is attempted first, followed by an external browser-capable launch.
  False results and platform exceptions have a localized error; double taps are
  blocked while launching. Missing phone/coordinates disable the respective action.
- Android 11+ queries include the fixed map hosts, packages and tel. There is no
  CALL_PHONE permission or background location permission.
- AZ/EN/RU labels, review dates, decimal ratings and integer-only budget display.

## Actually verified

- `flutter analyze`: no issues.
- `flutter test`: **72 tests pass** including all previous auth/foundation/list
  tests. Detail tests check exact public requests/envelopes, invalid IDs/ratings,
  first-page review order/limit, app/browser fallback including exceptions, safe
  dialer input, missing contact data, independent reviews retry, duplicate taps,
  menu navigation and 320px/1.4x text in AZ/EN/RU. The merged list review fixes
  add eight regressions for concurrent location/filter changes, sort edits before
  and after GPS completion, late GPS after reset, overlapping advancing pages and
  all four sort labels at 320px/200% text (including clipping bounds).
- Android 16 API 36 / Resto_API_36: the list and detail real-HTTP Prism integration
  tests both pass. Detail test follows list → detail → reviews → Week 3 menu
  placeholder → back to the same search. The PNGs `restaurant-detail-az.png` and
  `restaurant-reviews-az.png` are actual emulator captures, not design renders.
- Native Android launches additionally passed with actual installed apps/services:
  Google Maps installed → MapsActivity; Maps temporarily disabled → Chrome;
  Waze absent → Chrome; phone → dialer without placing a call; pregranted location
  → injected Baku GPS fix. See `week2-native-android.md` for exact evidence and limits.

## Not claimed / remaining dependencies

- Prism is a static schema/example mock, not a real restaurant backend. No live
  data, real search/filter evaluation or successful real-server multi-page result
  has been verified. The repeated Prism page is rejected instead of duplicated.
- The contract has no review sort parameter or ordering guarantee. We can select
  newest entries only from the returned first page, not the full database. Backend
  page 1 must be agreed as newest-first for a globally “recent” section.
- Installed Waze app routing is tested with launcher fakes, not a real Waze install.
  No untrusted APK was sideloaded. Real iOS app links/Keychain/location require a
  Mac/device and remain unverified. Chrome opened its first-run screen in fallback
  checks: browser launching is proved, not completed web route rendering.
- Menu content and ordering belong to Week 3 and remain an explicit placeholder.
  No review writing, orders, payment or backend functionality was added here.

## Repeat

Start `bun tool/start_mock.mjs` in apps/customer, then in another terminal:

```sh
flutter analyze
flutter test
flutter drive --driver=test_driver/integration_test.dart --target=integration_test/restaurant_detail_device_test.dart -d emulator-5554
flutter run --target=lib/main.dart -d emulator-5554
```

Open Dolma House without signing in, inspect its contact data, use Google Maps/Waze,
and scroll to reviews. No GPS permission is needed for directions to a restaurant.
Never distribute the standalone native-probe test APK as the customer app.
