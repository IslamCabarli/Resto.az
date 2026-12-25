# Payment provider onboarding · P02

**Not a live integration.** Only the existing local/staging sandbox speaks the currently documented session and HMAC callback format. No bank, wallet approval, money transfer, automatic chargeback handling or production checkout is enabled. A real integration needs an adapter and independent review, not just a switch.

## Current switches and boundary

- Set PAYMENT_DRIVER=none to disable the service, or fake in an isolated local/staging environment. The new variable has priority over the legacy PAYMENT_PROVIDER. An empty or unknown value is not a driver. When neither exists, only local defaults to fake. Set none explicitly in production. The staff/client applications need no provider secrets.
- The current payment operations are sandbox-only. Production rejects them with 404 before authentication, throttling and parsing. The simulation route is only registered on local/staging. The driver binding and fake implementation independently reject non-sandbox execution, including jobs. Disabled/unknown drivers on non-production return service unavailable. Do not move config caches, credentials or queue data between environments.
- The sandbox driver needs a separate high-entropy PAYMENT_WEBHOOK_SECRET (at least 32 random bytes). Never use test credentials in live environments. Sign the unchanged body under the [sandbox contract](../api/openapi.yaml). Do not log raw input, signatures, session references, authorization headers or payment data. A 202 acknowledges enqueue only. Never mark a customer paid on that response.

## Owner and provider decisions (all pending)

Record decisions, provider documentation versions and server secret-manager **references** privately. Do not put actual values into this document.

- [ ] Legal entity, acquiring bank, AZN support, supported countries, KYC, PCI scope, financial and privacy review, production operator and incident contact.
- [ ] Isolated sandbox account; separate live account, API authentication keys, scopes, expiry/rotation, allowlisted origins and egress. Verify the official API, SDK provenance, supported versions and support policy.
- [ ] Provider-approved HTTPS callback URL and versioned event format, signing method, key or webhook secret, key rollover window, clock tolerance, replay identifiers, retries, ordering, delivery deadlines and reconciliation API. No URL is registered yet.
- [ ] Apple Pay merchant ID and entitlements/certificates; Google Pay merchant ID, approval and tokenization settings. Confirm app identifiers, chain of custody and who decrypts tokens. Never send wallet secrets to Flutter.
- [ ] Split/payout capability versus platform custody, per-restaurant onboarding, payout frequency and reconciliation, fees, tax/fiscal documents, reversals, failed settlement, refunds and disputes. Independent security and accounting sign-off before real money.
- [ ] Confirm refund authorization, eligibility, partial vs full support, timing, idempotency, status transitions and escalation. Only full sandbox reversal postings are currently modeled; do not infer real refund rights.

## Adapter implementation sequence

1. Obtain signed-off technical documentation and official test vectors. Compare the actual data model to current constraints, including provider reference format, terminal statuses, wallet data and idempotency semantics. Add any mobile/API changes via an additive contract PR first. Use new migrations for new persistence; never rewrite existing migrations.
2. Implement PaymentProvider: stable driver name, createSession, WebhookVerifier::verifyWebhook, status and refund. Return normalized PaymentNotice values using integer qəpik only. The fake status lookup reads committed local state; null means unknown, not failed. A refund request is not settlement evidence. Do not assume that a real provider supports fake signatures or response fields.
3. Keep origin verification inside the adapter. Authenticate exact input before parsing; use provider-prescribed signature verification, time bounds, account binding, event deduplication and key management. Reject unknown events and mismatched currency/amount/reference. Add bounded timeouts and safe error mapping. Separate external I/O from retried DB transactions via a durable intent/outbox and provider idempotency before enabling external calls. The current createSession transaction is only safe for the local fake.
4. Register an explicit allowlisted driver and its config in AppServiceProvider and config/payments.php. Add an independently guarded live path under reviewed contracts. Do **not** remove the sandbox restrictions or make simulation reachable. Wire live request resources, callback headers, reconciliation and queue routing only after verifying their real contract.
5. Test duplicate opening, lost responses, webhook replay, wrong account/amount, signature failure, stale events, out-of-order events, queue outages, expired sessions, concurrent workers, refund replay and reporting. Preserve order-then-payment locking, immutable postings and one loyalty credit per order. Gross is before coupon; commission is floor(gross × 5 / 100), calculated with integer division. The platform funds the coupon. A wallet UI callback never confirms payment.
6. Rehearse the runbook on an isolated provider sandbox, review independently, record reconciliation evidence, rotate credentials and get the owner's approval for a staged rollout. Rollback: disable opening sessions first, preserve in-flight callbacks and encrypted work for reconciliation; never flush the queue.

## Retry and dead letters

Use Redis on the correct private prefix/queue and QUEUE_FAILED_DRIVER=database-uuids with the migrated failed_jobs table. Run a supervised worker for that queue; e.g. php artisan queue:work redis --tries=3 --timeout=60. Ensure retry_after exceeds the worker timeout. ApplyPaymentNotice is encrypted and contains only an internal payment ID and normalized status. Transient failures roll back and retry after 2 and 10 seconds, up to three attempts. Ledger/state mutations remain guarded on replay. Invalid signatures or input are rejected, not retried. A queue submission failure returns 503 and requires sender retry; a replay may queue a duplicate but must not duplicate settlement.

1. Alert on worker exit, old jobs and new failed_jobs rows. Limit inspection to the authorized operator, environment, time, queue and job UUID. Do not export payloads, dump stack traces or paste output into support tickets.
2. Pause retries for affected orders. Verify actual committed order/payment/ledger state and, once available, query the authoritative provider. Repair the cause and verify the application key, driver and queue identity. Never assume webhook arrival order is financial truth.
3. Only after reconciliation, retry **one** identified failed job using php artisan queue:retry <uuid> on that environment. Verify order state, the single original/reversal entry and loyalty effects. Escalate conflicts for independent manual review. Never use blanket retry, purge or manual SQL status changes.
