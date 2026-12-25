#!/usr/bin/env bash
# Both server deployment and the isolated rehearsal use this exact sequence.
# The caller validates the target, sets strict mode and defines dc() and backup().
rollout() {
    local root=$1
    dc build api-a
    dc up -d --wait --wait-timeout 150 db redis
    backup "$root"
    dc run --no-deps --rm -T api-a php artisan migrate --force --no-interaction
    activate
}

activate() {
    local service
    # New runtimes rebuild private Laravel caches before accepting work. Even
    # a same-SHA deployment must replace workers holding stale settings.
    dc up -d --no-build --pull never --no-deps --force-recreate --wait --wait-timeout 150 api-a api-b reverb worker
    for service in api-a api-b reverb worker; do
        dc exec -T "$service" php -r 'exit(is_readable(getenv("APP_CONFIG_CACHE")) ? 0 : 1);'
    done
    dc up -d --no-deps --force-recreate gateway
    dc up -d --pull never --no-deps --force-recreate --wait --wait-timeout 150 monitor
    dc exec -T gateway nginx -t
    dc exec -T gateway nginx -s reload
    dc exec -T monitor php /opt/resto/monitor.php --once
}
