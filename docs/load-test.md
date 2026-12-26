# T23 · Local order-flow measurements · 2026-12-19

**Local only.** Murad authorized continuing T23 locally while T22 external acceptance remains open. This is a short concurrent burst, not a VPS sizing guarantee, device benchmark, soak test, independent security assessment or a release approval. Tested source: 9a0d768d23718242786141c927357218111aad78. No real customer, restaurant, SMS or payment activity.

## Observed results

Each run started from a fresh isolated database. The final run additionally enforces a sampled peak of 200 VUs and the network alias. Both completed all 600 journeys and 1,800 requests, with **0 HTTP errors and 0 failed journeys** (each rate must be below 1%). PostgreSQL independently confirmed 600 created orders, 200 different owners, three orders each, five restaurants and 30 tables. All 600 orders matched two units at the stored unit price and subtotal minus discount, with no coupon deduction. No payments were created.

| Metric | First full run | Final run |
| --- | ---: | ---: |
| Peak virtual users | 200 | 200 |
| Requests/s | 310.87 | 310.62 |
| Journeys/s | 103.62 | 103.54 |
| List p95 (ms) | 992.56 | 996.67 |
| Menu p95 (ms) | 878.26 | 950.93 |
| Create order p95 (ms) | 944.71 | 859.66 |
| All HTTP requests p95 (ms) | 932.77 | 921.32 |
| Full journey p95 (ms) | 2638.30 | 2622.05 |

Request times use k6 response timings.duration (send, wait and receive; excludes connection setup). The full journey measures wall time including connection setup, parsing and checks, not a sum of percentiles. Final median HTTP: 587.53 ms; max: 1163.72 ms. Final median journey: 1734 ms; max: 2872 ms. No warm-up, no think time or user retries. About 5.8 seconds of load per run, all on one Docker Desktop engine (29.9.2, Linux amd64, 32 logical CPUs and 16,327,581,696 bytes reported to Docker). Network latency, catalog size, contention and capacity on an actual VPS will differ.

## P14 rerun · 2026-12-26

Tested the application at 7df98a6e, with the fixture correction in the P14 handoff. The first run exited 99 at k6 thresholds. The old synthetic users had no phone, which P05 treats as an anonymized identity: isolated order probes returned 401 with a missing identity versus 201 with a synthetic one. Only the disposable fixture changed. It now requires disabled SMS and push and creates 200 distinct synthetic guest identities. No change to user authorization, pricing, throttles, k6 scenario or thresholds.

| Metric | Corrected run 1 | Corrected run 2 |
| --- | ---: | ---: |
| Peak VUs | 200 | 200 |
| Completed journeys / HTTP requests | 600 / 1,800 | 600 / 1,800 |
| HTTP / journey failures | 0 / 0 | 0 / 0 |
| Requests/s | 292.13 | 289.13 |
| Journeys/s | 97.38 | 96.38 |
| List p95 (ms) | 1158.44 | 1099.49 |
| Menu p95 (ms) | 1020.25 | 1074.06 |
| Create order p95 (ms) | 1064.04 | 1106.96 |
| All HTTP requests p95 (ms) | 1070.80 | 1094.61 |
| Full journey p95 (ms) | 2901.10 | 3040.25 |

Both clean runs passed the original error-rate requirement (below 1%). Each separately reconciled all 600 orders, 200 owners, five venues, 30 tables, item totals and zero payments. Three index definitions checked. All three projects, including the failed run, reported cleanup. The latest HTTP p95 was about 19% above the historical 921.32 ms; the bursts are short and cannot isolate a cause. Treat this as a follow-up measurement for the real host, not a capacity guarantee. See [P14 verification](verification/P14_PRELAUNCH.md).

## Reproduce safely

Use only an approved local Docker Engine with Compose 2.24.4+ supporting !override and !reset (tested on Compose 5.6.1), BuildKit, Python 3.11+ and OpenSSL on PATH. Docker must use a local Unix socket or Windows named pipe. Do not set a remote Docker context. No application environment file, API URL, credentials or staging access needed. From the repository root, cache the pinned service images if missing (the application build also needs its normal image and package sources):

~~~sh
docker pull grafana/k6:1.6.1@sha256:a5ad6bc089a08d77c3ec49f3db8c6fa7a148e4073efcac44c675dbaf3568d8e1
docker pull postgis/postgis:16-3.4@sha256:44126d872ac91993766c341e369c539e8196614321765d36a6f1bab0419a5fa5
docker pull redis:7@sha256:6b645a37f49b0546582468706b32e71a8b7fbb5ba4583d0f9e27a8004716b738
docker pull nginx:stable-alpine@sha256:83cc137be6094da4a311e2882a048eb15d463ff06250f4c05dd611d27468bdce
python3 infra/load/run.py
~~~

On Windows the equivalent runner is `uv run --no-project python infra/load/run.py`. Do not start the overlay by hand. The runner checks the resolved configuration, creates a random project with its own private internal network, database, Redis and volumes, builds the non-dev T22 PHP image and migrates only the disposable database. No host ports. Two FPM replicas behind nginx with HTTPS; the private test certificate is trusted by k6 only. Reverb is a gateway dependency; background jobs, monitoring, external providers and payment flows are not exercised.

Only the fixture CLI uses LOCAL to run the guarded synthetic restaurant seeder. The API remains in staging mode. Five demo venues, 28 dishes each (24 available), AZ/EN/RU, 200 fresh synthetic guest accounts with short-lived Sanctum access generated only for this run. Fixture input passes through a private pipe into temporary memory-backed storage, not the command line, repository, log or report. Never turn on HTTP debug output or dump resolved configuration. Do not run the seeder separately.

Each VU performs three sequential GET /api/v1/restaurants → GET /api/v1/restaurants/{id}/menu → POST /api/v1/orders journeys. The first two are public. Only the creation request includes the synthetic customer's authorization. No redirects, no automatic resubmission. k6 checks response codes, availability, venue and table, item, unit and total amounts, and created state. The wrapper also checks PostgreSQL counts and accounting. Only a zero exit with passed=true, removed=true and verified counts qualifies. Two early launches stopped at container creation because YAML parsed the scratch mount as two paths. Quoting the mount fixed that; neither attempt is counted. Cleanup uses only the prechecked random project and its own image tag. If interrupted, identify the exact owned project before any cleanup; never remove development or staging volumes.

## Application checks

- Public list eager-loads translations and cuisines and projects sale availability in SQL. RestaurantSearchTest confirms four queries for the populated text search as the result set grows. Menu now selects the active venue ID without loading profile translations, cuisines or the sale badge. RestaurantCatalogTest counts six SELECTs for one and seventeen items, including categories, translations and discounts. The tests measure SQLite query counts; the load test measures the real PostgreSQL/PostGIS HTTP flow.
- Checked actual PostgreSQL index definitions after migration: restaurants GiST (location), orders B-tree (restaurant_id, status, id), payments unique B-tree (order_id, idempotency_key). No redundant indexes or migration changes. Index presence is not proof that every query plan uses an index.
- OTP requests: 3/600 seconds per phone and per IP. Verification: six ASCII digits, five attempts on a five-minute challenge. P09 adds separate pre-validation IP budgets for OTP requests and verifications (30 per minute each), as well as per-route budgets for other API operations; see [security checklist](security/CHECKLIST.md). Pay and sandbox completion share 20/minute per customer, signed callback intake 120/minute per IP. Order creation 20/minute per customer; history/detail share 120/minute per customer. Added coverage for shared read exhaustion, Retry-After, isolation between customers and writes, and recovery after 61 seconds. Staff budgets remain separate (120 reads, 60 writes per minute).
- Reviewed OTP phone/code validation, UUID idempotency header and method-only payment payload, strict JSON order shape and positive integers, table and item scoping, coupon ownership and server-side integer pricing. No change to API fields, rate budgets, provider configuration or authorization. Focused tests: 277 passed / 3688 assertions. No independent review implied.
- Final gates: 801 backend tests / 11273 assertions, Pint 182, strict Composer validation, uncached installed and locked Composer audits (both empty advisories and abandoned lists), dev-stack probe; enforced Flutter locks, localization generation, analysis and customer 229, restaurant 18, shared 4 tests passed. Environment file digests unchanged.
