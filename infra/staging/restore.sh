#!/usr/bin/env bash
# Only trusted, authenticated snapshots. Never accepts a target DSN or an existing DB.
set -euo pipefail
umask 077
cd "$(dirname "$0")/../.." 2>/dev/null || exit 1
[[ $# == 1 || ( $# == 2 && $2 == --retain ) ]] || { echo 'Usage: restore.sh ABSOLUTE_SNAPSHOT_DIRECTORY [--retain]' >&2; exit 2; }
[[ ( $1 == /* || $1 =~ ^[A-Za-z]:/ ) && -d $1 && ! -L $1 ]] || exit 2
[[ -z ${DOCKER_CONTEXT:-} && -z ${DOCKER_HOST:-} ]] || exit 2
case $(docker context inspect --format '{{.Endpoints.docker.Host}}') in
    unix:///*|npipe://*) ;;
    *) exit 2 ;;
esac
archive=$(cd "$1" && pwd -P)
(
    cd "$archive"
    for f in COMPLETE SHA256SUMS database.dump redis.rdb; do
        [[ -f $f && ! -L $f ]] || exit 1
    done
    # Accept both coreutils manifest conventions for these two fixed filenames only.
    expected=$(sha256sum -b database.dump redis.rdb)
    if ! printf '%s\n' "$expected" | cmp -s - SHA256SUMS; then
        printf '%s\n' "${expected//\*/ }" | cmp -s - SHA256SUMS || { echo 'Snapshot checksum mismatch.' >&2; exit 1; }
    fi
)
# The same digest-pinned local images as the deployed stack. No network or host mounts.
image() {
    local value
    value=$(awk -v prefix="$1@sha256:" '$1 == "image:" && index($2,prefix)==1 {print $2}' infra/docker-compose.prod.yml)
    [[ $value =~ @sha256:[0-9a-f]{64}$ ]] || exit 1
    printf '%s' "$value"
}
pg=$(image postgis/postgis:16-3.4)
redis=$(image redis:7)
docker run --pull never --rm -i --network none --log-driver none --tmpfs /scratch:mode=1777 \
    --entrypoint sh "$redis" -ec 'umask 077; cat >/scratch/dump.rdb; redis-check-rdb /scratch/dump.rdb' \
    < "$archive/redis.rdb" >/dev/null 2>&1 || { echo 'Invalid RDB or insufficient temporary space.' >&2; exit 1; }
owned=
cleanup() {
    if [[ $owned =~ ^[0-9a-f]{64}$ ]]; then docker rm -fv "$owned" >/dev/null; fi
}
trap cleanup EXIT
trap 'exit 1' INT TERM
POSTGRES_PASSWORD=$(openssl rand -hex 32)
export POSTGRES_PASSWORD
owned=$(docker run --pull never -d --network none --log-driver none --security-opt no-new-privileges \
    -e POSTGRES_USER=resto_owner -e POSTGRES_PASSWORD -e POSTGRES_DB=resto_boot "$pg")
unset POSTGRES_PASSWORD
[[ $owned =~ ^[0-9a-f]{64}$ ]] || exit 1
ready=0
for ((i=0; i<90; i++)); do
    if docker exec "$owned" pg_isready -h 127.0.0.1 -U resto_owner -d resto_boot >/dev/null; then ready=1; break; fi
    sleep 1
done
[[ $ready == 1 ]] || exit 1
# The image initializes PostGIS schemas in its boot database. Restore into
# an empty template0 database, never over those objects or an existing target.
docker exec "$owned" createdb -U resto_owner --template=template0 resto_recovery
query() {
    docker exec "$owned" psql -X -U resto_owner -d resto_recovery -Atq -v ON_ERROR_STOP=1 -c "$1"
}
query 'CREATE ROLE resto_app NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE;'
docker exec -i "$owned" pg_restore -U resto_owner -d resto_recovery --single-transaction --exit-on-error \
    < "$archive/database.dump" >/dev/null 2>&1 || { echo 'PostgreSQL restore failed.' >&2; exit 1; }
# Compare only version/count metadata in private recovery sessions, not user records.
[[ $(query "SELECT count(*) FROM pg_extension WHERE extname='postgis'") == 1 ]] || exit 1
if [[ $(query "SELECT to_regclass('public.migrations') IS NOT NULL") == t ]]; then
    count=$(query 'SELECT count(*) FROM migrations')
    [[ $count =~ ^[0-9]+$ ]] || exit 1
    printf 'Restored PostgreSQL / PostGIS; migrations=%s; Redis archive validated.\n' "$count"
else
    echo 'Restored pre-bootstrap database without migrations; Redis archive validated.'
fi
if [[ ${2:-} == --retain ]]; then
    printf 'Isolated recovery container (no network, anonymous volume): %s\n' "$owned"
    owned=
fi
