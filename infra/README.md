# Resto staging — operator runbook

**Not a live deployment.** T22 stays open until an authorized server deployment and an external HTTPS health response are verified. This is an isolated staging stack, not the development compose file. One host with two PHP-FPM replicas is not multi-host high availability. Fake payments only, no real SMS. The existing nonlocal OTP sender remains unavailable, never the fixed LOCAL code. Do not import real people or use live payment data.

## Before provisioning (owner decisions)

1. Approve a hosting account, budget, region, data residency and responsible operator. Provision a dedicated Linux x86-64 host with persistent encrypted disk, off-host encrypted backup space, Docker Engine and Compose v2.24+ with BuildKit, Git, Bash, Python 3, flock, curl, OpenSSL and sha256sum. Do not share this deployment with unrelated databases. Allow only SSH from authorized management addresses and TCP 443 from intended testers. Restrict the provider firewall too: published Docker ports may bypass a host firewall. Only the gateway publishes a port; never expose 5432, 6379, 9000, 8080 or 9443.
2. Buy or reuse a domain **you control**. Choose a dedicated hostname, e.g. staging.example.com, add its A record to the server, and add AAAA only after verifying IPv6 reachability. Use DNS-only routing for this configuration. Verify DNS and obtain a publicly trusted certificate for that name using an ACME client with DNS-01 or your provider. Provision automated renewal, including safe copying of the new full chain and key and reloading gateway before expiry. Do not point any records at this Windows workstation.
3. Use an authorized read-only Git checkout. Create a separate staging Sentry project, obtain its HTTPS DSN and configure alerts. Only a fixed outage message, timestamp, severity, environment and random event ID go to Sentry. This is not application exception capture. Also configure an independent external uptime check on GET https://<host>/api/v1/health (expected 200, JSON status ok) so a dead host/network can still be detected.

## Prepare once on the server

Use a dedicated, trusted Docker operator; Docker access is effectively administrative. Use a new checkout and an empty project namespace. Example from that operator's home directory:

~~~sh
git clone --single-branch --branch develop https://github.com/IslamCabarli/Resto.az.git resto-stage
cd resto-stage
sudo install -d -m 700 -o "$(id -un)" /etc/resto /etc/resto/tls /var/backups/resto
test ! -e /etc/resto/staging.env && install -m 600 infra/staging/server.env.template /etc/resto/staging.env
~~~

On the server only, install the certificate chain at /etc/resto/tls/fullchain.pem and its key (mode 600) at /etc/resto/tls/privkey.pem. Use actual files, not symlinks outside this directory. Nothing else belongs in this mount. Fill the private mode-600 file using a secure editor, **not** command-line values, tickets or chat. No shell sourcing, inline comments, shell commands, or environment interpolation in it. Do not display rendered compose config or container environment. Protect server access and preserve a separate encrypted recovery copy of the secrets.

* STAGING_HOST: exact lower-case DNS name; TLS_DIR=/etc/resto/tls. Default bind is loopback only; for the approved external deployment use the host's intended IPv4 interface or 0.0.0.0 with the provider firewall, RESTO_PORT=443. QR_BASE_URL is separate: leave blank unless an owned HTTPS origin matches the scanner's QR_HOST.
* APP_KEY: prefix base64: followed by 32 cryptographically random bytes in base64. For each of POSTGRES_PASSWORD, DB_PASSWORD, REDIS_PASSWORD, PAYMENT_WEBHOOK_SECRET and REVERB_APP_SECRET generate **different** 32-byte random values encoded as 64 lower-case hex characters. Generate with a server-side password manager or OpenSSL (rand -hex 32 / rand -base64 32) using private, non-logged output. Use a different random alphanumeric public REVERB_APP_KEY of 12–80 characters. SENTRY_DSN: the new staging project's HTTPS ingestion DSN. Never put these secrets into the Flutter app, Docker build arguments or Git.
* Keep the same secrets on repeat deployments. Changing env values alone does **not** rotate initialized Postgres roles. Preserve the Laravel key for encrypted jobs. The first run initializes a dedicated PostGIS database and a separate non-superuser application role. The runtime role has schema creation rights for migrations; this is a staging tradeoff, not a final production privilege split.

## One-command deployment

After approval, use the exact 40-hex develop merge SHA with both CI jobs green. The script checks a clean develop checkout, fetches only develop, rejects a different tip and performs a fast-forward only. It does not make a Git push. Set APPROVED_SHA to that reviewed value and run from the clone:

~~~sh
bash infra/staging/deploy.sh "${APPROVED_SHA:?set the approved green develop SHA}"
~~~

The script validates environment settings, builds the locked non-dev PHP 8.4 FPM image, starts dedicated DB/Redis, takes a pre-migration backup, applies migrations without seeding, and starts two API backends, Reverb, worker, nginx and monitor. Allow a maintenance window: containers can restart and WebSockets reconnect. Do not run simultaneous deployments, and review migrations for compatibility with the old worker before rollout. If validation fails, stop and inspect the named stage without publishing logs. Never run fresh, reset, volume deletion or blind rollback. Preserve previous images and backups. Roll forward via a reviewed fix on develop; use the previous image only after confirming schema compatibility.

From an authorized **external** client (replace the example host; never disable TLS verification):

~~~sh
curl -fsS --max-time 10 https://staging.example.com/api/v1/health
~~~

Require HTTP 200 and {"status":"ok"}, then verify tester access, the external monitor, alert delivery and certificate renewal. Mobile configuration: API_BASE_URL=https://<host>/api/v1, REVERB_URL=wss://<host> and only the public app key. Root /broadcasting/auth goes to Laravel. Public /app/ is the WebSocket handshake. Server publishing uses the same certificate and DNS alias on private port 9443, not the public listener. No public HTTP port. The monitor checks the TLS gateway internally every 30 seconds; after three failures it attempts an outage alert with bounded retries. No raw request access logs or application exceptions are exported. Use the server check below for an immediate internal health check.

~~~sh
bash infra/staging/ops.sh check
bash infra/staging/ops.sh backup
~~~

## Backups and recovery

On the server, configure the authorized operator's scheduler for a daily backup. Example cron entry (adapt the checkout path and ensure Docker is in PATH):

~~~text
17 2 * * * cd /srv/resto-stage && /bin/bash infra/staging/ops.sh backup
~~~

Monitor job failures, disk capacity and freshness. Only directories with COMPLETE and verified SHA256SUMS qualify. Snapshots in /var/backups/resto include an archive checked using pg_restore --list and a Redis RDB checked with redis-check-rdb. They contain sensitive data; restrict permissions, encrypt off-host, test restores regularly and agree retention before deleting anything. The script does not silently prune or upload. Each deployment also takes local snapshots before migrations. These are separate DB and Redis snapshots, not a distributed transaction. Quiesce writes and drain workers for a coordinated recovery point.

For a recovery drill, use a **different, empty** isolated host or project. Verify checksums, create the same roles and extension on a fresh PostGIS target, and restore using pg_restore --exit-on-error with the owner role into the empty DB. Compare migration versions, records and financial totals before switching traffic. Validate the RDB with redis-check-rdb. Restore it to fresh Redis storage with no old AOF present, loading RDB first and enabling AOF afterwards. Keep workers disconnected until queued jobs are reconciled against database state; do not replay old financial jobs blindly. Keep the staging key and database credentials available through the approved secret store. Never restore over production or shared development data.

## Local verification only · 2026-12-19

* Built the production Dockerfile from an allowlisted context. PHP 8.4.28, non-root www-data, no .env in the image; PHP-FPM config and monitor syntax checked. Dedicated randomized compose namespace, isolated volumes, ephemeral TLS certificate, temporary trust config only inside the fixture, no public listener, only loopback on a random port. No host trust-store change.
* Two complete local smoke runs. The final run migrated the disposable database as a non-superuser, verified PostGIS, saw both PHP-FPM backends across six HTTPS 200 health requests using a fixture-only replica header, and checked discovery and anonymous staff 401. API A wrote a shared Redis cache entry and API B removed it. Verified the worker process, WSS connection establishment, HTTPS monitor, pg_dump archive and Redis snapshot formats. Restored the archive into a separate database and checked 16 migration records. The temporary project, including volumes, was removed. Primary env files were unchanged.
* Three configuration checks against resolved settings with simulated server paths: reject missing DSN, accept a well-formed fixture, reject debug. One Windows harness launch lacked OpenSSL in its PATH; reran with the installed executable path. No test event sent to Sentry. Shell scripts syntax-checked; a clean Linux server checkout, live DNS/TLS, external monitor, scheduler, full host script invocation, off-host backups and Sentry receipt are not verified here. Do not mark T22 complete based on local tests.
