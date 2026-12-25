#!/bin/sh
# Generate private caches in each new runtime, never in a build layer or shared volume.
set -eu
umask 077
case "$*" in
    php-fpm*|"php artisan queue:work"*|"php artisan reverb:start"*)
        php artisan config:cache --quiet
        php artisan route:cache --quiet
        php artisan view:cache --quiet
        ;;
esac
exec docker-php-entrypoint "$@"
