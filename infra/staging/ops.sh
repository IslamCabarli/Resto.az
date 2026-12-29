#!/usr/bin/env bash
# Dedicated Linux staging checkout only. Never source the dotenv file.
set -euo pipefail
umask 077
cd "$(dirname "$0")/../.."
branch=${RESTO_BRANCH:-develop}
ref=$(git rev-parse HEAD)
[ "$(git branch --show-current)" = "$branch" ] && [ -z "$(git status --porcelain)" ] || { echo "Clean $branch checkout required." >&2; exit 1; }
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
  deploy|rollback|reload-tls) flags+=(--verify-tls) ;;
esac
dc config --format json | python3 infra/staging/preflight.py "${flags[@]}"
source infra/staging/backup.sh
source infra/staging/rollout.sh
case "${1:-}" in
  backup) backup /var/backups/resto ;;
  daily)
    backup /var/backups/resto
    python3 infra/staging/retention.py /var/backups/resto
    ;;
  expire-verified)
    [[ $(stat -c '%u:%a' /var/backups/resto) == "$(id -u):700" ]] || exit 1
    python3 infra/staging/retention.py /var/backups/resto --expire-verified
    ;;
  check) dc exec -T monitor php /opt/resto/monitor.php --once ;;
  rollback)
    old=${2:-}
    [[ $# == 3 && $old =~ ^[a-f0-9]{40}$ && $old != "$ref" && $3 == --compatible ]] || exit 2
    # Only a previously deployed, reviewed ancestor with identical migration and
    # deployment inputs. No git reset, image fetch, schema rollback or queue replay.
    git merge-base --is-ancestor "$old" "$ref"
    git diff --quiet "$old" "$ref" -- backend/database/migrations infra
    env -i PATH="$PATH" HOME="$HOME" docker image inspect "resto-staging:$old" >/dev/null
    backup /var/backups/resto
    ref=$old
    activate
    echo "Internal check passed on prior image $ref. Verify externally and roll forward."
    ;;
  reload-tls)
    dc exec -T gateway nginx -t
    dc exec -T gateway nginx -s reload
    # Check a new connection after the graceful reload, not a reused session.
    sleep 2
    dc exec -T monitor php /opt/resto/monitor.php --once
    echo 'Internal HTTPS passed. Verify the renewed leaf and expiry externally.'
    ;;
  deploy)
    [ "$(git rev-parse "origin/$branch")" = "$ref" ] || { echo "Update to the approved origin/$branch commit first." >&2; exit 1; }
    rollout /var/backups/resto
    echo "Staging HTTPS internal check passed at $ref. Verify the external URL."
    ;;
  *) echo 'Usage: bash infra/staging/ops.sh deploy|backup|daily|expire-verified|check|reload-tls|rollback SHA --compatible' >&2; exit 2 ;;
esac
