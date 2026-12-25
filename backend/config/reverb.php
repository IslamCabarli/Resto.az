<?php

$connection = config('broadcasting.connections.reverb');

return [
    'default' => 'reverb',
    'servers' => ['reverb' => [
        'host' => env('REVERB_SERVER_HOST'),
        'port' => (int) filter_var(env('REVERB_SERVER_PORT'), FILTER_VALIDATE_INT),
        'hostname' => env('REVERB_HOST'),
        'options' => ['tls' => []],
        'max_request_size' => 262144,
        'scaling' => ['enabled' => false],
        'pulse_ingest_interval' => 15,
        'telescope_ingest_interval' => 15,
    ]],
    'apps' => [
        'provider' => 'config',
        'apps' => config('broadcasting.default') !== 'reverb' ? [] : [[
            'key' => $connection['key'], 'secret' => $connection['secret'], 'app_id' => $connection['app_id'],
            'options' => $connection['options'],
            'allowed_origins' => [$connection['options']['host']],
            'ping_interval' => 45, 'activity_timeout' => 30,
            'max_message_size' => 10000, 'max_channels_per_connection' => 1,
            'accept_client_events_from' => 'none',
        ]],
    ],
];
