#!/usr/bin/env bash
# Run via ops.sh; caller defines dc() for this deployment only.
backup() (
    set -euo pipefail
    umask 077
    root=$1
    mkdir -p -m 700 "$root"
    dest=$(mktemp -d "$root/$(date -u +%Y%m%dT%H%M%SZ)-XXXXXXXX")
    # Keep unfinished backups visibly incomplete; never prune automatically.
    dc exec -T db pg_dump -U resto_owner -d resto_stage -Fc > "$dest/database.dump"
    dc exec -T db pg_restore --list < "$dest/database.dump" > /dev/null
    scratch=/tmp/backup-$(basename "$dest").rdb
    trap 'dc exec -T redis rm -f -- "$scratch" >/dev/null' EXIT
    dc exec -T redis redis-cli --rdb "$scratch" >/dev/null
    dc exec -T redis redis-check-rdb "$scratch" >/dev/null
    dc cp "redis:$scratch" "$dest/redis.rdb"
    chmod 600 "$dest/redis.rdb"
    (cd "$dest" && sha256sum database.dump redis.rdb > SHA256SUMS && touch COMPLETE)
    printf 'Verified local snapshots: %s\n' "$dest"
)
