# Resto smoke checks

Run from the repository root with Node.js 24.21 or a compatible newer version. No npm install. The CLI exits 0 only on PASS. Errors name the failed step, never the response body or input. Run the offline tests with `node --test tools/smoke.test.mjs`.

## Read-only (default)

~~~sh
BASE_URL=https://your-authorized-host.example node tools/smoke.mjs
~~~

Replace the placeholder with the canonical HTTPS origin, optionally ending in /api/v1. No credentials, query, fragment, other paths or redirects. The default and explicit SMOKE_ENV=production perform only three public GETs: health, restaurant list and the first venue's menu. The check expects an active restaurant and an available priced item. No OTP, token, QR, write, subscription or retry is attempted, even if sandbox variables exist. An empty catalog fails the readiness check. A trusted certificate is required; never disable TLS validation.

## Local and staging (writes, only on dedicated test data)

Use an approved isolated target with Redis, a running worker or synchronous test queue, Reverb and a dedicated test restaurant. These checks create a real database order, a **fake** payment and a kitchen ticket. Ledger and loyalty records can change. This is not a cleanup command. Never use a persistent customer, active dining table or public kitchen for these tests. Use ephemeral fixtures or reconcile the results explicitly before repeating.

Supply these environment variables through the operator's private process environment (not Git, shell history, CI traces, screenshots or a shared dotenv):

| Name | Required value |
| --- | --- |
| BASE_URL | Exact API origin or origin plus /api/v1. Local only accepts localhost or loopback IP; staging requires HTTPS. |
| SMOKE_APPROVED_ORIGIN | Independently approved scheme, host and optional non-default port, no trailing slash. Do not derive it programmatically from BASE_URL. |
| SMOKE_TABLE_TOKEN | Raw token of a dedicated synthetic test table, not a URL. Disable request logging for query strings and payment paths before testing. |
| SMOKE_CUSTOMER_PHONE | Dedicated authorized test phone in Azerbaijan international format, with no staff role. |
| SMOKE_STAFF_TOKEN | Short-lived bearer value without the Bearer prefix. Must belong to current staff with assignment and membership for that table's venue. Never use an admin token. |
| REVERB_APP_KEY | Public key configured by the operator. Never use the Reverb secret. |
| SMOKE_LOCAL_WS_PORT | Optional distinct local WebSocket port. Staging always uses WSS at the same origin as the API. |

The selected mode must also match the optional X-Resto-Sandbox header on a successful, uncached health response. The API only emits it in local or staging with fake payments configured. Missing, mismatched or ambiguous values stop the run before private requests. Do not inject or proxy-cache this header. Keep one stable environment on the approved host throughout the run. The signal is not an authentication mechanism.

~~~sh
# Local: uses the server's existing LOCAL-only test OTP.
SMOKE_ENV=local node tools/smoke.mjs

# Staging: after separate approval for an SMS test, supply one fresh six-digit
# code via a private pipe. Bash example: wait for CHECK OTP verify before typing.
{ IFS= read -rs value </dev/tty && printf '%s\n' "$value"; } | SMOKE_ENV=staging node tools/smoke.mjs
~~~

On staging the code must arrive via non-interactive stdin within 90 seconds, as a single write. The local shortcut is rejected. A managed test adapter can provide that input instead of a terminal. The included staging deployment disables SMS; expect a red OTP request there until a separately authorized delivery adapter is available. A log-only sender does **not** deliver a code. Never read OTPs from logs, expose a test bypass or point the runner at live payment credentials. No staff OTP or token creation is performed by the tool. Revoke the supplied test staff token after use.

The script resolves the QR and checks its menu, validates the staff assignment, verifies the customer OTP, authorizes a private subscription via root /broadcasting/auth, then creates one order. It checks integer server totals and requires a fake provider session with the same amount. A simulation acknowledgment is not settlement: both the customer's committed paid status and a matching OrderCreated event on the subscribed restaurant channel must arrive. Only status reads are polled. No automatic order or payment retry. The runner attempts logout of the newly created customer session and closes the socket on success and failure. On timeout or ambiguous failure, reconcile any open order/payment and revoke leftover test sessions before another attempt.

## Local acceptance boundary

A disposable PostgreSQL/PostGIS and Redis setup with real HTTP, HTTPS gateway, Laravel Reverb and WSS was exercised in five modes. Production-mode read-only passed. Staging mode aimed at that server stopped at health. Staging without SMS stopped at OTP request. Local and isolated staging with an in-memory delivery fixture each committed one sandbox payment and delivered the matching private kitchen event. The fixture passed the randomly issued staging code through an isolated pipe, not logs or a public endpoint. Two paid orders, two payout rows and zero residual customer tokens were verified. No public host, carrier SMS or bank transaction was tested. See [GO_LIVE](GO_LIVE.md) for the separate deployment gates.
