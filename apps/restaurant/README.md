# Resto Kitchen

Android/iOS staff client (`az.resto.restaurant`). Android phones (shortest display side below 600 dp) request upright portrait; swipe horizontally to reach the other ticket lanes. Tablets and iOS keep the landscape request where the OS allows it. Uses [resto_core](../../packages/resto_core), a separate native sandbox and its own staff session. Sign in using a staff account with a matching membership and restaurant assignment. Never copy customer credentials.

## Run

From this directory with Flutter 3.50.1:

~~~sh
flutter pub get --enforce-lockfile
flutter gen-l10n
flutter analyze --no-pub
flutter test --no-pub --reporter expanded
flutter run --dart-define=API_BASE_URL=https://api.example.com/api/v1 --dart-define=REVERB_URL=wss://socket.example.com --dart-define=REVERB_APP_KEY=PUBLIC_APP_KEY
~~~

Substitute the actual API origin and Reverb host/public key. Never embed signing secrets, session tokens or payment credentials. Use HTTPS and WSS. Android emulator LOCAL debug requires an explicit API_BASE_URL, e.g. http://10.0.2.2:8000/api/v1. See [P01 builds](../../docs/release/README.md). For a LOCAL debug socket you may use ws://10.0.2.2:8080 and, when host translation requires it, REVERB_ORIGIN matching the allowed origin. Without socket settings the app uses REST only. See the [Reverb setup](../../docs/api/realtime.md) for queue and server prerequisites. SMS delivery outside LOCAL is not connected.

## Operation

* AZ/EN/RU. New = paid, Preparing = accepted or preparing, Ready = ready. The only actions progress paid → accepted → preparing → ready → served. Served, cancelled and refunded tickets leave the board. The clock shows order creation in device local time, not time since payment.
* Active foreground: keep awake, reconcile via authenticated staff GET every five seconds even when live, retry lost connections on subsequent successful refreshes after backoff. The initial snapshot is silent. A newly seen paid ticket triggers a banner, highlight and best-effort alert (Android notification stream or platform system sound). Check volume, Do Not Disturb and physical audibility before service.
* Transient refresh errors mark the last view stale and disable changes. Backgrounding closes the connection, removes private cards and releases the wake lock; resume requires a fresh snapshot. A 401/403 clears the board and stops polling. Sign out and sign back in after access is restored. Existing socket membership is not continuously revoked server-side.
* The current contract sends full history on refresh. Do not assume large-venue throughput from the LOCAL timing test. No release signing or live payment capability is configured here.

See [two-device verification](verification/t19-kitchen.md) for the opt-in LOCAL test and its limits.
