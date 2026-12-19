<?php

// Never fall back to a log broadcaster: order notes are private.
$scheme = env('REVERB_SCHEME', 'https');
$host = env('REVERB_HOST', '127.0.0.1');
$key = env('REVERB_APP_KEY');
$secret = env('REVERB_APP_SECRET');
$id = env('REVERB_APP_ID');
$enabled = env('BROADCAST_CONNECTION') === 'reverb'
    && is_string($secret) && strlen(trim($secret)) >= 32
    && is_string($key) && preg_match('/\A[A-Za-z0-9_-]+\z/', $key)
    && is_string($id) && preg_match('/\A[A-Za-z0-9_-]+\z/', $id)
    && is_string($host) && filter_var($host, FILTER_VALIDATE_DOMAIN, FILTER_FLAG_HOSTNAME)
    && ($scheme === 'https' || ($scheme === 'http' && in_array(env('APP_ENV'), ['local', 'testing'], true)));

return [
    'default' => $enabled ? 'reverb' : 'null',
    'connections' => [
        'null' => ['driver' => 'null'],
        'reverb' => [
            'driver' => 'reverb', 'key' => $key, 'secret' => $secret, 'app_id' => $id,
            'options' => ['host' => $host, 'port' => (int) env('REVERB_PORT', 443), 'scheme' => $scheme, 'useTLS' => $scheme === 'https'],
            'client_options' => ['connect_timeout' => 2, 'timeout' => 4, 'allow_redirects' => false],
        ],
    ],
];
