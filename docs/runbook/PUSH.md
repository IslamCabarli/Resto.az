# Optional customer push boundary · P13

**Off by default. No FCM connection.** The customer app continues to poll its own order and the kitchen uses private Reverb with REST reconciliation. No mobile SDK, permission prompt, service account, device enrollment or notification delivery is enabled by this change. Do not describe a log marker as a delivered message.

## Operator setup

- Apply the reviewed `create_push_devices` migration normally after backup. It creates one empty table; no users are enrolled. Do not roll it back with active registrations.
- `PUSH_DRIVER=none` or blank disables registration and notifications. Unknown drivers fail closed. `PUSH_DRIVER=log` is only for disposable LOCAL or staging fixtures (also isolated tests). The supplied staging Compose file pins `none` and preflight enforces that value. A production process cannot use `log`, even with debugging enabled. Reload cached settings and restart the API and workers together after an approved change.
- In an isolated test with synthetic users and destinations, register a customer session and change a paid order's status through the normal staff workflow. At info level, expect one constant `Sandbox order update notification.` entry per eligible session per committed transition. Never log request bodies, tokens, IDs, device fingerprints, user data, order contents, headers or transport errors. Do not enable verbose HTTP logging. Disabled and rolled-back transitions must leave no marker.

## Contract and lifecycle

Use the authenticated JSON operations in [OpenAPI](../api/openapi.yaml) over trusted HTTPS, after explicit user consent. The API is not an FCM token validator.

1. `POST /api/v1/me/push-token` accepts only `platform` (`android` or `ios`) and `device_token` (16–4096 visible non-space ASCII characters) in the JSON body. No account ID, credentials in the URL or free text. A successful 204 has no body. Re-registration replaces only the current session's destination. Another session cannot claim it: 409 requires unregistering from that session or revoking the old bearer, not a forced transfer. Guest/customer only; never bind a staff tablet.
2. `DELETE /api/v1/me/push-token` removes only the current session's registration, repeatedly and even while disabled. Call on opt-out. Successful server logout and account deletion also remove registrations via the session foreign key. Removing local storage without reaching the server is **not** revocation. Reconcile unreachable logouts and expired sessions before enabling any external sender. Re-register on token rotation only after verifying the active account and consent.
3. Both writes share a 12/minute per-customer limit in addition to the route budget. Handle 401 by ending the session, 403 by refusing enrollment, 422 by correcting input and 429 by respecting Retry-After. A disabled registration returns 503; keep polling. Avoid submitting real tokens to the log driver.
4. Tokens are encrypted with Laravel's application key. A unique keyed digest prevents cross-session attachment, even during concurrent registration. The log provider does not load or decrypt destinations. Protect backups and APP_KEY separately. Before key rotation, stop enrollment, plan re-encryption **and digest renewal** with collision checks, or explicitly revoke registrations with authorization and obtain fresh consent. Never rotate silently. Review retention, process deletion requests again after recovery, and do not restore notifications automatically from a backup.

## Before any real provider

The integration point is `App\Services\Push\PushProvider`. `OrderPush` listens for model status changes and computes eligible sessions only after commit. The current signal is best effort, not a durable outbox. Only server-side work is prepared here. No undocumented FCM URL, payload or credential format is assumed.

- Obtain owner approval, platform accounts, official SDK/API documentation, credentials, processor terms and updated legal/store disclosures. Review notification consent, retention/expiry, data residency, lock-screen privacy and device ownership verification. An opaque destination supplied by a client does not prove ownership.
- Implement and explicitly bind an approved provider. Never pass raw credentials, tokens or order snapshots into queue payloads. Use an encrypted, deduplicated outbox with bounded retries; check active session, consent, token freshness and account scope again immediately before delivery. Invalidate confirmed stale tokens without affecting replacement registrations. Never send private order information; refresh over authenticated REST.
- In each authorized customer build handle platform permission denial, opt-out, foreground/background delivery, account switching, token refresh and unavailable logout. Keep service credentials on the backend only. Do not enable background notifications or release new privacy declarations until the actual integration is independently reviewed and tested on devices. Polling remains authoritative.
