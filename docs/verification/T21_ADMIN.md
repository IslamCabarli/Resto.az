# T21 — onboard a restaurant and print table cards

For a trusted backend operator. These commands add no web login, role assignment, HTTP route or external QR service. The dry run with Filament 5.12.7 found that its support package allows Illuminate 13 but requires ext-intl, absent in the approved Docker runtime. We used the plan's JSON alternative instead of ignoring platform checks or adding a second auth surface. The only new packages are bacon/bacon-qr-code 3.1.1 (QR matrix) and dasprid/enum 1.0.7. No previous package versions changed.

## Operator steps

1. Confirm the target environment, backup and permission to publish the venue's business contact. Start from [the template](../../backend/resources/examples/restaurant.json). Copy it to an access-restricted working file **outside version control**. Do not edit the committed template in place. Use an authorized business contact; the provided placeholder intentionally fails validation.
2. Review the slug, coordinates, translated text, integer prices, availability and actual table numbers. Copy the file into a private path inside the target PHP container. In the example below, run from the project root and substitute that path. Keep the source out of logs and the public directory.
3. Validate. The first command checks content, existing cuisine codes and slug without inserting anything. The second **immediately publishes** a new active venue with its menu and tables, atomically. Run it once after review. Record the new ID. Existing slugs are rejected; this is not an update tool. If interrupted, verify the venue before any retry.

~~~sh
docker compose -f infra/docker-compose.yml exec -T php php artisan restaurants:import /tmp/venue.json --check
docker compose -f infra/docker-compose.yml exec -T php php artisan restaurants:import /tmp/venue.json
~~~

4. Set QR_BASE_URL to the verified HTTPS origin matching QR_HOST in the customer app, no path, port, trailing slash, credentials, query or fragment. Never assume a domain is owned. With cached config, refresh it in the normal deployment process. For an uncached local trial, substitute the actual ID and the approved origin below; the example host is a placeholder. Confirm the mobile scanner is built for the same host.

~~~sh
docker compose -f infra/docker-compose.yml exec -T -e QR_BASE_URL=https://restaurant.example php php artisan tables:qr-pdf 6
~~~

5. The command prints a relative path under backend/storage/app/restaurant-print (container /app/storage/app/restaurant-print). Each run creates a different private file, not different tokens. Do not publish the PDF or put it in tickets, commits, logs or an unprotected cloud folder. Restrict host permissions as well as container permissions, especially on Windows mounts. Print A4 at actual size, six cards per sheet. Cut between cards without trimming the white borders. Scan each one with the customer app and verify both venue and table number before placement. Remove the temporary input file and digital print copies according to the operator's retention policy.

## JSON format

* One UTF-8 object, ≤ 1 MiB. No unknown fields. slug: lowercase ASCII letters/digits and single separating hyphens, ≤ 100 characters. phone: +994 and nine digits, first digit nonzero. Numeric lat/lng. Optional cuisines: up to 20 unique existing cuisine codes; leave empty if none.
* translations on the venue, every category and each item: az required; en and ru optional, with existing API fallback to az. Each locale needs a nonempty name (≤ 255 characters). Venue also needs address. Venue/item description optional. Maximum 4000 characters for address or description.
* categories: 1–50 in display order. kind: starter, main, drink, dessert or other. 1–200 items per category, ≤ 1000 total. price_minor is an integer 0–2147483647 in AZN qəpik (e.g. 550 means 5.50 AZN). is_available is optional boolean, default true. The existing database triggers calculate budgets; the file cannot set prices for orders or derived totals.
* tables: 1–200 unique positive integers ≤ 2147483647. Tokens come from 16 random bytes on creation. Do not provide tokens or users. No staff membership is created: use separately authorized provisioning for kitchen access.

## Verification · 2026-12-19

* The initial test template was outside the backend container mount. Moved it to backend/resources/examples, then all 81 focused admin/isolation tests passed (532 assertions). Includes no-write preflight, duplicate refusal, rollback at last table, strict price and locale input, no staff changes, QR privacy, repeated print and inactive venue/invalid origin rejection.
* From a prepared document in an isolated LOCAL PostgreSQL/PostGIS environment with five seeded venues: **22 seconds** through check, import and PDF retrieval. This is automated processing time, not human menu transcription. The new venue had three categories, four items including one unavailable item, seven tables, an existing cuisine and a derived budget of 2500 qəpik. User and membership counts unchanged. A second import refused the slug and venue count stayed at six.
* An independent PDFium renderer read both A4 pages. ZXing decoded seven distinct QR images from the rendered cards in memory. All seven resolved over real HTTP to the new restaurant and matching table number. Eleven HTTP calls including health, EN/RU detail and EN menu. Exact origin/segment shape, table labels, mode 0600 inside the container and no cleartext tokens in command output were checked. No public host or domain was contacted. Disposable container, private PDF and database removed. Both env files unchanged.
* The Composer install wrapper timed out during optimized autoload generation. Verified installed versions, runtime autoload and no pending install/update/removal by dry run; prior lock entries and metadata were identical apart from the content hash. Strict validation and both fresh audits passed. Backend 798 tests / 11119 assertions, Pint 181 and real dev-stack check passed. Flutter analysis clean and 229 + 18 + 4 tests passed.
* Static self-review only. No physical printing, live business publishing or new user access. Check paper contrast, camera scan and correct table placement before use.
