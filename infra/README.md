# Resto staging — operator runbook

Start with [the go-live checklist](../docs/runbook/GO_LIVE.md) for the local rehearsal, host-mode selection, rollback and recovery drill. For deployment and retention use Python 3.11+ and Docker Compose 2.24.4+.

**Not a live deployment.** T22 stays open until an authorized server deployment and an external HTTPS health response are verified. This is an isolated staging stack, not the development compose file. One host with two PHP-FPM replicas is not multi-host high availability. Fake payments only, no real SMS. The staging stack pins [SMS_DRIVER=none](../docs/sms/PROVIDER_CHECKLIST.md); login requires an approved sender, never the fixed LOCAL code. Do not import real people or use live payment data.

## Before provisioning (owner decisions)

1. Approve a hosting account, budget, region, data residency and responsible operator. Provision a dedicated Linux x86-64 host with persistent encrypted disk, off-host encrypted backup space, Docker Engine and Compose v2.24.4+ with BuildKit, Git, Bash, Python 3, flock, curl, OpenSSL and sha256sum. Do not share this deployment with unrelated databases. Allow only SSH from authorized management addresses and TCP 443 from intended testers. Restrict the provider firewall too: published Docker ports may bypass a host firewall. Only the gateway publishes a port; never expose 5432, 6379, 9000, 8080 or 9443.
2. Use a stable public IPv4 as described below, **or** use a DNS name you control. For DNS only, choose a dedicated hostname, e.g. staging.example.com, add its A record to the server, and add AAAA only after verifying IPv6 reachability. Use DNS-only routing for this configuration. Verify DNS and obtain a publicly trusted certificate for that name using an ACME client with DNS-01 or your provider. Provision automated renewal, including safe copying of the new full chain and key and reloading gateway before expiry. Do not point any records at this Windows workstation.
3. Use an authorized read-only Git checkout. After approval, configure an optional dedicated staging Sentry DSN and alerts. Empty disables reporting. Only fixed incident categories and non-user event metadata may leave the monitor; see [monitoring](../docs/runbook/MONITORING.md). Also configure an independent external uptime check on GET https://<host>/api/v1/health (expected 200, JSON status ok) so a dead host/network can still be detected.

## Domain-free staging for the mobile apps

No consumer website or branded domain is required. Reserve a **stable, dedicated public IPv4** on the approved host, verify the allocation with the provider and keep it assigned for the lifetime of any test build, QR or certificate. A private, shared or changing IP is not suitable. Preflight checks syntax, not ownership or reachability. Do not point builds at an address you do not control. Before releasing an IP, retire affected apps, credentials and QR sheets, and revoke the certificate as appropriate. A later IP change requires rebuilding clients and replacing affected QR material.

1. Obtain a trusted leaf with that exact **IP address SAN**. A DNS-only certificate does not work for an IP URL. For [Let's Encrypt IP certificates](https://letsencrypt.org/2026/03/11/shorter-certs-certbot.html) use a current supported Certbot (5.4+), a configured ACME account and an approved validation path. The following is a server-only example for **standalone** validation. It needs separate permission for public inbound TCP 80 for HTTP-01 at issuance and every renewal. Reserve that port exclusively for the ACME responder, never Laravel or a public application. If this is not approved or not available, stop; do not weaken the firewall or certificate checks.

~~~sh
# PUBLIC_IP is the approved, assigned IPv4, not a hostname or URL.
sudo certbot certonly --dry-run --standalone --preferred-profile shortlived --ip-address "${PUBLIC_IP:?}"
# Only after successful validation and approval for public issuance:
sudo certbot certonly --standalone --preferred-profile shortlived --ip-address "${PUBLIC_IP:?}"
~~~

2. Do not use a test CA in staging. Install the matching full chain and unencrypted private key as regular files in the private directory below; never mount the ACME account or all of /etc/letsencrypt. Use the same IP as STAGING_HOST, API_BASE_URL=https://<IP>/api/v1 and REVERB_URL=wss://<IP>. For in-app QR tests only, use the same bare IP in QR_HOST and https://<IP> in QR_BASE_URL. QR is parsed in the scanner, not a web landing page. Do not print permanent cards for a temporary address.
3. IP certificates are short lived (about six days). **Before relying on staging**, enable automated renewals at least twice daily with retry alerts and an independent expiry check. Configure a server-managed deploy hook limited to this certificate lineage. It should copy the verified pair into new mode-600 files as the trusted operator, retain the previous valid pair privately outside the mount, replace both files by rename within the mounted directory (do not replace the directory), then run the following as that operator from the approved checkout. Serialize the entire copy and reload with deployments. Never run a developer checkout as root via Certbot.

~~~sh
bash infra/staging/ops.sh reload-tls
~~~

4. Deploy and reload check key permissions and pairing, certificate identity and chain using Python and the host's OpenSSL trust store. Reload tests nginx configuration, signals graceful reload and checks internal HTTPS without rebuilding or migrating. On failure alert the operator immediately; restore the previous pair only if still valid. Verify the served leaf fingerprint and new expiry over a fresh, trusted external connection, not just a successful internal check. Rehearse renewal and hook execution, including a failed renewal alert. Do not claim automatic renewal from a successful manual reload alone.

## Prepare once on the server

Use a dedicated, trusted Docker operator; Docker access is effectively administrative. Use a new checkout and an empty project namespace. Example from that operator's home directory:

~~~sh
git clone --single-branch --branch develop https://github.com/IslamCabarli/Resto.az.git resto-stage
cd resto-stage
sudo install -d -m 700 -o "$(id -un)" /etc/resto /etc/resto/tls /var/backups/resto
test ! -e /etc/resto/staging.env && install -m 600 infra/staging/server.env.template /etc/resto/staging.env
~~~

On the server only, install the certificate chain at /etc/resto/tls/fullchain.pem and its key (mode 600) at /etc/resto/tls/privkey.pem. Use actual files, not symlinks outside this directory. Nothing else belongs in this mount. Fill the private mode-600 file using a secure editor, **not** command-line values, tickets or chat. No shell sourcing, inline comments, shell commands, or environment interpolation in it. Do not display rendered compose config or container environment. Protect server access and preserve a separate encrypted recovery copy of the secrets.

* RESTO_HOST_MODE: auto by default for existing hosts; prefer explicit ipv4 or domain. STAGING_HOST: canonical public IPv4 or exact lower-case DNS name; TLS_DIR=/etc/resto/tls. Default bind is loopback only; for the approved external deployment use the host's intended IPv4 interface or 0.0.0.0 with the provider firewall, RESTO_PORT=443. QR_BASE_URL is separate: leave blank unless an owned HTTPS origin matches the scanner's QR_HOST.
* APP_KEY: prefix base64: followed by 32 cryptographically random bytes in base64. For each of POSTGRES_PASSWORD, DB_PASSWORD, REDIS_PASSWORD, PAYMENT_WEBHOOK_SECRET and REVERB_APP_SECRET generate **different** 32-byte random values encoded as 64 lower-case hex characters. Generate with a server-side password manager or OpenSSL (rand -hex 32 / rand -base64 32) using private, non-logged output. Use a different random alphanumeric public REVERB_APP_KEY of 12–80 characters. SENTRY_DSN: optional staging HTTPS ingestion DSN, blank by default. Never put these secrets into the Flutter app, Docker build arguments or Git.
* Keep the same secrets on repeat deployments. Changing env values alone does **not** rotate initialized Postgres roles. Preserve the Laravel key for encrypted jobs. The first run initializes a dedicated PostGIS database and a separate non-superuser application role. The runtime role has schema creation rights for migrations; this is a staging tradeoff, not a final production privilege split.

## One-command deployment

After approval, use the exact 40-hex develop merge SHA with both CI jobs green. The script checks a clean develop checkout, fetches only develop, rejects a different tip and performs a fast-forward only. It does not make a Git push. Set APPROVED_SHA to that reviewed value and run from the clone:

~~~sh
bash infra/staging/deploy.sh "${APPROVED_SHA:?set the approved green develop SHA}"
~~~

The script validates environment settings, builds the locked non-dev PHP 8.4 FPM image, starts dedicated DB/Redis, takes a pre-migration backup, applies migrations without seeding, and recreates two API backends, Reverb, worker, nginx and monitor. Runtime entrypoints cache configuration in private container memory and routes/views locally before serving; never copy runtime caches or commit a running container to an image. Allow a maintenance window: containers can restart and WebSockets reconnect. Do not run simultaneous deployments, and review migrations for compatibility with the old worker before rollout. If validation fails, stop and inspect the named stage without publishing logs. Never run fresh, reset, volume deletion or blind rollback. Preserve previous images and backups. Roll forward via a reviewed fix on develop; use the previous image only after confirming schema compatibility.

From an authorized **external** client (replace the example host; never disable TLS verification):

~~~sh
curl -fsS --max-time 10 https://staging.example.com/api/v1/health
~~~

Require HTTP 200 and {"status":"ok"}, then verify tester access, the external monitor, alert delivery and certificate renewal. Mobile configuration: API_BASE_URL=https://<host>/api/v1, REVERB_URL=wss://<host> and only the public app key. Root /broadcasting/auth goes to Laravel. Public /app/ is the WebSocket handshake. The monitor and staging publisher connect directly to the internal gateway service with cURL CONNECT_TO, preserving the configured IP or hostname for TLS verification. Publishing uses private port 9443, never the public listener. Compose does not publish an HTTP port. The monitor checks the TLS gateway internally every 30 seconds; after three failures it attempts an outage alert with bounded retries. No raw request access logs or application exceptions are exported. Use the server check below for an immediate internal health check.

~~~sh
bash infra/staging/ops.sh check
bash infra/staging/ops.sh backup
~~~

## Backups and recovery

On the server, configure the authorized operator's scheduler for a daily backup. Example cron entry (adapt the checkout path and ensure Docker is in PATH):

~~~text
17 2 * * * cd /srv/resto-stage && /bin/bash infra/staging/ops.sh daily
~~~

Monitor job failures, disk capacity and freshness. Only directories with COMPLETE and verified SHA256SUMS qualify. Snapshots in /var/backups/resto include an archive checked using pg_restore --list and a Redis RDB checked with redis-check-rdb. They contain sensitive data; restrict permissions, encrypt off-host, test restores regularly and agree retention before deleting anything. Daily mode reports candidates older than 14 days; no silent deletion or upload. Only the separate expire-verified operation removes unmodified, explicitly off-site-verified copies after approval; see the go-live checklist. Each deployment also takes local snapshots before migrations. These are separate DB and Redis snapshots, not a distributed transaction. Quiesce writes and drain workers for a coordinated recovery point.

For a recovery drill, use a **different, empty** isolated host or project. Verify checksums, create the same roles and extension on a fresh PostGIS target, and restore using pg_restore --exit-on-error with the owner role into the empty DB. Compare migration versions, records and financial totals before switching traffic. Validate the RDB with redis-check-rdb. Restore it to fresh Redis storage with no old AOF present, loading RDB first and enabling AOF afterwards. Keep workers disconnected until queued jobs are reconciled against database state; do not replay old financial jobs blindly. Keep the staging key and database credentials available through the approved secret store. Never restore over production or shared development data.

## Local verification only · 2026-12-19

* Built the production Dockerfile from an allowlisted context. PHP 8.4.28, non-root www-data, no .env in the image; PHP-FPM config and monitor syntax checked. Dedicated randomized compose namespace, isolated volumes, ephemeral TLS certificate, temporary trust config only inside the fixture, no public listener, only loopback on a random port. No host trust-store change.
* Two complete local smoke runs. The final run migrated the disposable database as a non-superuser, verified PostGIS, saw both PHP-FPM backends across six HTTPS 200 health requests using a fixture-only replica header, and checked discovery and anonymous staff 401. API A wrote a shared Redis cache entry and API B removed it. Verified the worker process, WSS connection establishment, HTTPS monitor, pg_dump archive and Redis snapshot formats. Restored the archive into a separate database and checked 16 migration records. The temporary project, including volumes, was removed. Primary env files were unchanged.
* Three configuration checks against resolved settings with simulated server paths: reject missing DSN (historical; optional since P10), accept a well-formed fixture, reject debug. One Windows harness launch lacked OpenSSL in its PATH; reran with the installed executable path. No test event sent to Sentry. Shell scripts syntax-checked; a clean Linux server checkout, live DNS/TLS, external monitor, scheduler, full host script invocation, off-host backups and Sentry receipt are not verified here. Do not mark T22 complete based on local tests.

## IPv4 and renewal verification · 2026-12-19 (local only)

* Rebuilt the production image. Separate disposable projects for an IP-only SAN (documentation address 192.0.2.22) and a DNS-only SAN (stage.resto.test). Loopback transport, temporary fixture trust; no public port or DNS record. Both modes passed twice. In each final run: 13 configuration checks, four TLS preflight checks (trusted, wrong identity, untrusted, unsafe key mode), six HTTPS health successes across both replicas, discovery, anonymous staff 401, shared Redis, WSS, worker, signed private Reverb test publish, backup formats and PostgreSQL restore. Windows fixture simulated Linux paths and POSIX mode bits; TLS checks used actual OpenSSL and temporary certificates.
* Wrong-IP validation failed as intended for HTTPS, monitor and worker publish. Replaced the certificate and key in the test mount, tested nginx configuration, reloaded nginx, confirmed internal health and compared the served leaf to the replacement via a fresh trusted connection. Removed both projects and their volumes. No host trust change. This tested the component commands, not the Linux wrapper, public ACME challenge, scheduled renewal or authorized external staging.
