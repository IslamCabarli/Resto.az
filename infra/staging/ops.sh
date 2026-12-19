#!/usr/bin/env bash
# Dedicated Linux staging checkout only. Never source the dotenv file.
set -euo pipefail
umask 077
cd "$(dirname "$0")/../.."
ref=$(git rev-parse HEAD)
[ "$(git branch --show-current)" = develop ] && [ -z "$(git status --porcelain)" ] || { echo 'Clean develop checkout required.' >&2; exit 1; }
conf=/etc/resto/staging.env
[ -f "$conf" ] && [ ! -L "$conf" ] && [ "$(stat -c %a "$conf")" = 600 ] || { echo 'Missing private mode-600 staging file.' >&2; exit 1; }
exec 9> /etc/resto/operations.lock
flock -n 9 || { echo 'Another staging operation is active.' >&2; exit 1; }
dc() {
    env -i PATH="$PATH" HOME="$HOME" RESTO_IMAGE="resto-staging:$ref" docker compose \
        --env-file "$conf" -p resto-staging -f infra/docker-compose.prod.yml "$@"
}
# Check resolved values in memory only. Never print compose config or DSNs.
flags=()
case "${1:-}" in
  deploy|reload-tls) flags+=(--verify-tls) ;;
esac
dc config --format json | python3 infra/staging/preflight.py "${flags[@]}"
source infra/staging/backup.sh
case "${1:-}" in
  backup) backup /var/backups/resto ;;
  check) dc exec -T monitor php /opt/resto/monitor.php --once ;;
  reload-tls)
    dc exec -T gateway nginx -t
    dc exec -T gateway nginx -s reload
    # Check a new connection after the graceful reload, not a reused session.
    sleep 2
    dc exec -T monitor php /opt/resto/monitor.php --once
    echo 'Internal HTTPS passed. Verify the renewed leaf and expiry externally.'
    ;;
  deploy)
    [ "$(git rev-parse origin/develop)" = "$ref" ] || { echo 'Update to the approved origin/develop commit first.' >&2; exit 1; }
    dc build api-a
    dc up -d --wait --wait-timeout 150 db redis
    backup /var/backups/resto
    dc run --no-deps --rm -T api-a php artisan migrate --force --no-interaction
    dc up -d --no-build --wait --wait-timeout 150 api-a api-b reverb worker
    # Re-render mounted nginx templates and certificates even if the mount path is unchanged.
    dc up -d --no-deps --force-recreate gateway
    dc up -d --no-deps --force-recreate --wait --wait-timeout 150 monitor
    dc exec -T gateway nginx -t
    dc exec -T gateway nginx -s reload
    dc exec -T monitor php /opt/resto/monitor.php --once
    echo "Staging HTTPS internal check passed at $ref. Verify the external URL."
    ;;
  *) echo 'Usage: bash infra/staging/ops.sh deploy|backup|check|reload-tls' >&2; exit 2 ;;
esac
