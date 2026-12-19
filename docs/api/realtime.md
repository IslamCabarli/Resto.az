# Kitchen order stream · Reverb (Pusher protocol 7)

## Configuration

Use a dedicated environment and Redis queue. Install the locked backend dependencies. Rebuild the project PHP image from infra/php/Dockerfile: Reverb needs pcntl in CLI PHP. Start the HTTP API, **one** Reverb process (php artisan reverb:start) and a Redis worker (php artisan queue:work redis --sleep=1). The API, worker and server must share the same application settings. Restart them after rotation. Do not enable WebSocket frame debugging or log signatures, bearer headers, raw events, notes or signed publishing URLs.

- BROADCAST_CONNECTION=reverb, REVERB_APP_ID and REVERB_APP_KEY (letters, digits, underscore or dash), REVERB_APP_SECRET (dedicated random secret, >=32 bytes). Only the public app key goes to clients. Never use APP_KEY or PAYMENT_WEBHOOK_SECRET. With incomplete settings no subscription is signed; a legacy log driver is not used to publish orders.
- REVERB_HOST, REVERB_PORT and REVERB_SCHEME address the publisher target. HTTPS is required outside local/testing. REVERB_SERVER_HOST and REVERB_SERVER_PORT are the bind address and port (default loopback 8080). No extra ports are published by default. For an isolated local Docker Android test use a one-off service with loopback-only port mappings, server bind 0.0.0.0 inside the container, REVERB_HOST=127.0.0.1 for a worker in the same container, and the emulator gateway 10.0.2.2 for the device. Do not expose a plaintext listener publicly.
- Client connections must send an Origin with host equal to REVERB_HOST. Use WSS through a TLS reverse proxy outside LOCAL. Origin is not authorization. This version has a single Reverb process, no horizontal fan-out configuration, one channel per socket and no client-generated events.

## Subscribe

1. Open wss://<host>/app/<public-app-key>?protocol=7&client=resto&version=1.0. Read socket_id from the JSON data of pusher:connection_established. Respond to pusher:ping with pusher:pong.
2. Use the **API origin**, not the WebSocket server or /api/v1 prefix. Send POST /broadcasting/auth with Authorization: Bearer <staff token>, Accept: application/json and Content-Type: application/json. No query string. Example body (illustrative identifiers only):

~~~json
{"socket_id":"123.456","channel_name":"private-restaurant.1.orders"}
~~~

3. The logical Laravel channel is restaurant.{id}.orders. On the wire the prefix is mandatory. The server checks the current staff role, restaurant assignment and matching membership. Another restaurant, guest, admin or stale membership is refused. On 200 use the top-level auth string in pusher:subscribe data alongside channel set to the exact wire name. Wait for pusher_internal:subscription_succeeded. No data wrapper for the authorization response. Never reuse a signature across socket IDs.
4. 401: authenticate again. 403: discard venue state and stop. 422: correct the handshake. 429: respect Retry-After. 503 or network failure: poll the authenticated staff endpoint and reconnect with backoff. Fetch current orders after subscribing and after reconnecting. Always close on logout, user change or access loss. Authorization is checked on each new subscription, **not continuously**; removal does not evict an existing Reverb socket. Keep a periodic authenticated access check and plan server-side disconnects before deployment.

## Events

- OrderCreated: once payment changes a stored order to paid. Not sent on customer creation, failure or a duplicate success.
- OrderStatusChanged: subsequent committed staff transitions and refunds. Cancellation of an unpaid created order is not sent.

The Pusher frame's data decodes to the [Order](openapi.yaml) resource itself, without another envelope: id, status, restaurant_id, table, items, subtotal_minor, discount_minor, coupon_minor, total_minor, created_at. Items include the frozen name, quantity, unit_price_minor, menu_item_id and optional note. Money is integer qəpik. No customer profile, bearer, session, payment, QR or coupon identifiers. Only accept the expected channel and matching restaurant_id.

Events are delivery hints, not a second source of truth. Jobs are encrypted, dispatched after commit and retried up to three attempts. Outages, delayed or duplicate events, a crash between commit and enqueue, or a payload exceeding the 256 KiB server request limit can require reconciliation. Deduplicate by order ID, do not regress status from stale events and refresh GET /api/v1/staff/orders when in doubt. Poll every five seconds as fallback. Never replay the payment to recover a missing event.
