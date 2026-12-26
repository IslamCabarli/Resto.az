# From a clean host to a Resto pilot

**Deployment target: isolated staging, not financial production.** A passed local drill does not authorize public access. The stack fixes APP_ENV=staging, fake payments and disabled SMS; do not enter customer data, issue real coupons, charge cards or promise delivery. No consumer website is required. Use the [server runbook](../../infra/README.md) for private settings, backup handling and IP certificate details.

## 1. Rehearse before provisioning

From the repository root, with local Linux containers, Compose 2.24.4+, Git Bash or Linux Bash, Python 3.11+, OpenSSL, GNU coreutils and cmp:

~~~sh
bash infra/staging/deploy.sh --rehearse
~~~

If necessary set PYTHON to the absolute interpreter path. Allow disk space and network access to build the locked image and retrieve the pinned base images. The runner requires a local Docker socket, no Docker host/context override, and an unused random project. It does not use the server dotenv, developer DB, public host, Git fetch or server locks. It creates an ephemeral test identity, no published ports, an internal network and empty storage. The same rollout as the server builds, backs up, migrates, starts both replicas, worker, Reverb, gateway and monitor, then checks HTTPS through the gateway. The synthetic venue dry-run must leave the catalog empty before import and private QR PDF export. Re-activation checks service replacement without migrating again. An extra snapshot contains synthetic rows; a separate no-network PostGIS instance must recover the expected count and integer sum. The drill also checks RDB integrity, retention guards and corrupt-dump rejection. Success requires passed and cleaned in the result, exit 0. On interruption inspect only the reported project; never prune Docker globally.

## 2. Prepare a dedicated server (approval required)

- [ ] Record owner, approved budget, region/data residency, incident contact, planned downtime, retention, recovery targets, monitoring and a tested encrypted off-host destination. For a small pilot start with Linux x86-64, 4 vCPU, 8 GiB RAM and 75 GiB SSD or more; size for backups, logs, builds and restore headroom. This is a starting estimate, not a capacity guarantee. Prefer a stable IPv4. Patch the OS and enable time sync, encrypted storage and secure secret recovery.
- [ ] Use SSH keys, a dedicated operator and read-only Git access. Docker access is root-equivalent. Restrict SSH to operator source addresses at the provider. Default-deny inbound, expose TCP 443 only to approved clients. Allow TCP 80 for standalone HTTP-01 validation/renewal where required; never expose PostgreSQL, Redis, FPM, Reverb 8080, private publisher 9443 or Docker. Test from outside; Docker-published ports can bypass host firewall rules. Verify outbound package, DNS, ACME and monitoring access.
- [ ] Install trusted Docker Engine/Compose with BuildKit, Git, Bash, Python, flock, OpenSSL, cmp, curl, CA roots, coreutils, a scheduler and supported Certbot. Clone clean develop into /srv/resto-stage. Follow **Prepare once** in the server runbook: mode 700 operator-owned /etc/resto, /etc/resto/tls and /var/backups/resto, mode 600 /etc/resto/staging.env from the template. Use distinct random secrets. Optionally set an approved Sentry DSN per [monitoring](MONITORING.md); blank disables outbound events. No dotenv sourcing, secret arguments, shell tracing, container env dumps or rendered Compose output. Keep the same Laravel key, DB credentials and signing secrets across upgrades. Back them up separately.
- [ ] Set RESTO_HOST_MODE=ipv4 with a stable IP SAN or RESTO_HOST_MODE=domain with an owned DNS name. Legacy auto infers the family; explicit mismatches fail preflight. STAGING_HOST has no scheme, port or path. For DNS set an A record to the assigned address. Publish AAAA only with verified routed IPv6, firewall and listening support; otherwise remove stale AAAA. Verify authoritative/public resolution, CAA permission for Let's Encrypt and certificate identity. Bind loopback first. Configure TLS_DIR=/etc/resto/tls with the matching regular files fullchain.pem and privkey.pem (key mode 600); never mount the entire ACME directory.

### IP-dən domenə keçid (also the DNS-first certificate procedure)

1. Confirm domain control, lower TTL in advance, inventory every API, WSS, QR, app association and monitor URL. Reserve a maintenance window. A single gateway accepts one name: do not strand old builds; plan coordinated client replacement or separately approved parallel hosting.
2. Configure and verify the A/AAAA records and HTTP-01 reachability above. Set DOMAIN to the approved hostname in the operator shell, configure the ACME account and ensure port 80 is free.
3. Test with **sudo certbot certonly --dry-run --standalone -d "$DOMAIN"**. Only after approval run **sudo certbot certonly --standalone -d "$DOMAIN"**. For IP-only certificates follow the short-lived IP instructions instead. No automatic paid registration or live issuance in deployment.
4. Securely retain the previous settings and TLS pair. Copy the new matching chain/key from the specific Certbot lineage as private regular files, validating the pair and DNS SAN before installation. Set RESTO_HOST_MODE=domain, STAGING_HOST and, for same-host table links, QR_HOST; clear a conflicting legacy QR_BASE_URL. Prepare authorized association identifiers per the [release checklist](../release/README.md).
5. Deploy the approved SHA as below, not just a TLS reload: Laravel, nginx and Reverb cache the host. Check external HTTPS, WSS and app association responses without bypassing TLS verification.
6. Set up automated renewal at least twice daily with a lineage-restricted deploy hook: validate the pair, stage copies privately, atomically replace each file under the deployment maintenance lock, run **bash infra/staging/ops.sh reload-tls** as operator, verify the served leaf externally and alert on errors/expiry. Restore the old valid pair if reload fails. Test renewal using Certbot's dry run; never install a test chain.
7. Update external checks, both clients' API_BASE_URL and kitchen REVERB_URL/public key, plus customer QR_HOST; rebuild with the approved configuration and verify on target devices.
8. Regenerate, test and replace every printed card. Keep the previous address under owner control until retirement is verified. If cutover fails, restore the old valid TLS/settings together, redeploy the approved configuration and retest old clients/cards.

## 3. Deploy, inspect, roll back

- [ ] Confirm the exact approved 40-hex develop merge SHA and both green CI jobs. Verify registry access, disk headroom and compatible migrations. Drain traffic and workers before inconsistent schema or recovery-sensitive changes. On the dedicated host, from the clean checkout:

~~~sh
bash infra/staging/deploy.sh "${APPROVED_SHA:?approved green SHA required}"
bash infra/staging/ops.sh check
~~~

- [ ] The command fetches only develop, verifies its tip, fast-forwards, validates resolved settings/TLS, builds, snapshots PG and Redis, runs migrate --force, recreates processes with private config, route and view caches, checks nginx and internal HTTPS. New databases are not seeded. Check deployment status and run read-only validation before opening the approved bind on 443. Never dump private config or container logs into reports.
- [ ] From a separate authorized network confirm TLS identity and **curl --fail --silent --show-error https://$STAGING_HOST/api/v1/health** returns HTTP 200 with only status=ok. Test restaurant listing, WSS and monitor delivery independently. Keep the release closed on failures; local success is not server acceptance.
- [ ] For a code-only regression, pause traffic, reconcile outstanding jobs, confirm the previous deployed SHA, image provenance, schema, settings and job compatibility. With owner approval run **bash infra/staging/ops.sh rollback "$PRIOR_SHA" --compatible**. Only a local earlier ancestor with unchanged migration and infra inputs qualifies. This snapshots first and re-activates without rebuilding or reversing migrations. It does not reset Git. Check internal and external results, document the running image and roll forward through a new reviewed develop PR. If inputs changed or the prior image is unavailable, use a reviewed forward fix instead. No blind down migrations, queue flush, volume replacement or reset.

## 4. First operator, restaurant and table cards

1. The first administrator is the named server operator, not a public signup. T21 uses restricted Artisan commands, not an admin website. Provision the operator's approved key and verify access to the dedicated staging project. **Do not seed a demo admin or promote an existing user.** If an app-level admin is required, stop for authorization, identity verification and an audited create-only provisioning procedure for a new reserved number; there is no self-service admin bootstrap. Admin is not kitchen staff. Real kitchen access separately requires a verified new staff identity, restaurant assignment and matching membership. No OTP workaround when SMS is disabled.
2. Obtain venue approval; validate AZ/EN/RU names, menu in integer qəpik, coordinates and table numbers against the [import format](../verification/T21_ADMIN.md). Omit optional cuisine codes if the fresh catalog has none. Replace the rejected phone placeholder only with approved synthetic data in staging. Take a backup and place the private JSON outside Git. Select the running api-a container by project/service, verify a single match, then use a unique private upload path. The command without --check immediately publishes an active venue and requires separate approval.

~~~sh
set -eu
umask 077
api=$(docker ps -q --filter label=com.docker.compose.project=resto-staging --filter label=com.docker.compose.service=api-a)
[[ $api =~ ^[0-9a-f]{12,64}$ ]]
venue=$(docker exec "$api" mktemp /tmp/resto-venue.XXXXXXXX)
docker exec -i "$api" sh -c 'cat > "$1"' sh "$venue" < "${VENUE_FILE:?private validated JSON}"
docker exec "$api" php artisan restaurants:import "$venue" --check
# Only after approval:
docker exec "$api" php artisan restaurants:import "$venue"
docker exec "$api" rm -- "$venue"
~~~

3. Remove the private upload on failure as well. Confirm the ID, public menu and budget. With a verified QR_HOST run **docker exec "$api" php artisan tables:qr-pdf "$VENUE_ID"**. Copy only the returned relative PDF from /app/ into a new private directory, restrict it to mode 600 and remove the temporary container copy after checking it. Print privately; verify each table with a real device before placement. No raw QR values or printed URLs in logs or support tickets.

## 5. Daily backups and real recovery

- Schedule the operator's cron at 02:17 UTC (UTC scheduler): `17 2 * * * cd /srv/resto-stage && /bin/bash infra/staging/ops.sh daily`. Alert on failures, a missing verified backup within 26 hours, free space, and missed off-site replication. Quiesce writes for a coordinated snapshot; PG and Redis are not one atomic transaction. Keep at least 14 days locally, subject to approved retention. Daily mode reports expiry but cannot certify off-site copies.
- Transfer completed snapshots encrypted to a separate approved destination. Authenticate the manifest independently, retrieve a copy, verify checksums and perform a recovery drill. Only after off-site restore verification may the operator copy that **verified** manifest back as OFFSITE_VERIFIED beside the matching SHA256SUMS. Never generate this marker automatically from the local backup. With explicit retention approval schedule **bash infra/staging/ops.sh expire-verified** separately. It only removes strictly named complete sets older than 14 days with matching confirmation and recalculated checksums. No remote deletion. Investigate skipped, incomplete or changed sets manually.
- On a separate, isolated encrypted recovery host, have the pinned images available locally. Allow adequate temporary memory for the RDB. Only restore trusted archives; a PostgreSQL dump can contain executable SQL. Run **bash infra/staging/restore.sh "$ABSOLUTE_SNAPSHOT_DIR"**. It validates both hashes and RDB format and restores PostgreSQL transactionally into a new empty database with no network, never over an existing target. By default it discards this temporary instance and its anonymous volume. A snapshot taken before initial migration has no application records.
- For authorized investigation add **--retain** to keep the newly restored, isolated container. Record its exact ID privately. Use docker exec with psql -X -U resto_owner -d resto_recovery to compare migration versions, counts, balances, commissions and payouts against the recovery point. The restored application role cannot log in. Keep workers disconnected; reconcile deletion records and payment/queue state before any approved cutover. Validate Redis recovery separately in fresh storage without old AOF; follow the [recovery instructions](../../infra/README.md#backups-and-recovery). No automatic Redis replay or traffic switch. Destroy only the retained drill container and its anonymous volume after verification and explicit authorization.

## 6. Release decision

Record time, commit, checks, recovery point, rollback owner and unresolved risks. External TLS/WSS, independent alert delivery, off-host recovery, lawful processing and deletion policy, bank and SMS approval, store signing, physical app/QR/kitchen acceptance and owner release authorization remain separate gates. Do not change staging into production by flipping a flag.
