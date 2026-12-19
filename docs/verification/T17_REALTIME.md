# T17 — Restaurant-only order updates · 2026-12-19

Source ac9b43fe42f7ba8492fdc307c9f82af60f478d28, HTTP handshake contract #41. See [channel protocol, configuration and fallback](../api/realtime.md).

## Implementation and checks

- Checked Packagist before adding laravel/reverb 1.15.0. The locked resolution added 13 packages including Reverb, no updates or removals. No migrations, existing env files or provider credentials changed. Neither the existing long-running PHP container nor the database volumes were replaced.
- Initial real connection failed: Reverb's CLI command needed SIGINT and the existing development image lacked pcntl. Added that extension to the Dockerfile. Built a separate project image; user 1000, PHP 8.4.28, Composer 2.11.3, pcntl and PostgreSQL extensions verified. Anyone using an old image must rebuild before starting Reverb.
- Exact private channel syntax, Sanctum, current staff role + assigned venue + matching pivot, stale membership, 60/minute throttle, disabled configuration, transaction rollback, duplicate success/refund, encrypted delivery, snapshot consistency, unpaid cancellation and unavailable queue behavior covered. Authorization returns the top-level Pusher auth field, not an API resource. Delivery uses the allowlisted OrderResource and never the raw Eloquent model. Errors in notification delivery do not turn an already committed mutation into a failed request.
- Initial focused 143 tests/1479 assertions across channel, guards, staff and payments. Fixed Pint method argument spacing and added the queue-outage regression; final channel suite 13/194. Final full suite on rebuilt image 784 tests/10852 assertions, Pint 172, strict validation and dev stack passed. First fresh audit timed out contacting Packagist (curl 28, 10005 ms); retained evidence and repeated both uncached installed and locked audits on unchanged source, both passed. Flutter analyze and 229 tests passed. Static self-review, no independent signoff claimed.

## Real transport

Two successful isolated runs, each with a fresh seeded PostgreSQL database, nonce-scoped Redis prefix and queue, one worker, actual Reverb and HTTP servers in a temporary container and a Bun WebSocket client. Ports bound only to loopback; the signing secret was generated in the temporary process. No primary transactions or shared queue consumption.

1. Open three sockets. Exercise 15 HTTP requests in total per run, including anonymous 401, guest and other venue 403, invalid handshake 422. A direct unsigned subscription received a Pusher error. Both authorized staff subscribed to their respective restaurants.
2. Create a customer order. No event at creation or session opening. Complete through LOCAL simulation. The intended socket received OrderCreated with paid status, exactly matching the customer's detail, including frozen items and note. Replay completion; no additional creation event.
3. Other restaurant status change 404. Correct staff accepted the order; OrderStatusChanged matched both PATCH and the customer's GET. The other venue and unsigned connection received no order frames. Removed membership only in the disposable fixture; fresh authorization was refused. No failed jobs, one payout, queue drained. Owned containers, databases and queues removed, both env files unchanged.
4. Measured from the **start of the simulation HTTP request** to observed paid frame: 3075 ms and 4333 ms. The second run included 1831 ms until HTTP acknowledgement and 2502 ms after acknowledgement. These are local samples, not payment-commit-to-tablet latency or a T19 pass. No production throughput or eviction of existing sockets was tested.
