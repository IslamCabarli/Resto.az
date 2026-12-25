<?php

// Never fall back to a log broadcaster: order notes are private.
$scheme = env('REVERB_SCHEME');
$host = env('REVERB_HOST');
$key = env('REVERB_APP_KEY');
$secret = env('REVERB_APP_SECRET');
$id = env('REVERB_APP_ID');
$port = (int) filter_var(env('REVERB_PORT'), FILTER_VALIDATE_INT);
$client = ['connect_timeout' => 2, 'timeout' => 4, 'allow_redirects' => false];
// Compose aliases cannot route an IP literal. Connect privately while preserving
// the signed request URL, Host header and TLS certificate identity.
$gateway = env('REVERB_STAGING_GATEWAY', false) === true;
if ($gateway && env('APP_ENV') === 'staging' && $scheme === 'https' && $port === 9443
    && defined('CURLOPT_CONNECT_TO') && is_string($host)) {
    $client['curl'] = [CURLOPT_CONNECT_TO => ["{$host}:9443:gateway:9443"]];
}
$enabled = env('BROADCAST_CONNECTION') === 'reverb'
    && (! $gateway || isset($client['curl']))
    && is_string($secret) && strlen(trim($secret)) >= 32
    && is_string($key) && preg_match('/\A[A-Za-z0-9_-]+\z/', $key)
    && is_string($id) && preg_match('/\A[A-Za-z0-9_-]+\z/', $id)
    && $port >= 1 && $port <= 65535
    && is_string($host) && filter_var($host, FILTER_VALIDATE_DOMAIN, FILTER_FLAG_HOSTNAME)
    && ($scheme === 'https' || ($scheme === 'http' && in_array(env('APP_ENV'), ['local', 'testing'], true)));

return [
    'default' => $enabled ? 'reverb' : 'null',
    'connections' => [
        'null' => ['driver' => 'null'],
        'reverb' => [
            'driver' => 'reverb', 'key' => $key, 'secret' => $secret, 'app_id' => $id,
            'options' => ['host' => $host, 'port' => $port, 'scheme' => $scheme, 'useTLS' => $scheme === 'https'],
            'client_options' => $client,
        ],
    ],
];
