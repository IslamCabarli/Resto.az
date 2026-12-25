<?php

namespace App\Support;

use RuntimeException;

final class ProductionConfig
{
    // Inspect resolved configuration, not env(), so cached and uncached boot agree.
    public static function check(): void
    {
        foreach ([
            'app.key', 'app.url', 'tables.qr_host', 'tables.qr_base_url',
            'database.connections.pgsql.host', 'database.connections.pgsql.database',
            'database.connections.pgsql.username', 'database.connections.pgsql.password',
            'database.redis.default.host', 'database.redis.default.password',
            'reverb.servers.reverb.host', 'reverb.servers.reverb.hostname',
        ] as $field) {
            if (! is_string(config($field)) || trim(config($field)) === '') {
                throw new RuntimeException('Missing required production configuration: '.$field);
            }
        }

        $key = config('app.key');
        $url = config('app.url');
        $qr = config('tables.qr_host');
        $port = config('reverb.servers.reverb.port');
        if (config('app.debug') !== false
            || ! str_starts_with($key, 'base64:') || strlen((string) base64_decode(substr($key, 7), true)) !== 32
            || ! preg_match('~\Ahttps://([a-zA-Z0-9.-]+)(?::[0-9]{1,5})?\z~', $url, $match)
            || ! filter_var($url, FILTER_VALIDATE_URL)
            || ! filter_var($match[1], FILTER_VALIDATE_DOMAIN, FILTER_FLAG_HOSTNAME)
            || ! filter_var($qr, FILTER_VALIDATE_DOMAIN, FILTER_FLAG_HOSTNAME)
            || config('tables.qr_base_url') !== 'https://'.$qr
            || config('database.default') !== 'pgsql'
            || config('cache.default') !== 'redis' || config('queue.default') !== 'redis'
            || config('broadcasting.default') !== 'reverb'
            || config('broadcasting.connections.reverb.options.scheme') !== 'https'
            || ! is_int($port) || $port < 1 || $port > 65535) {
            throw new RuntimeException('Invalid production configuration. Check the release runbook.');
        }
    }
}
