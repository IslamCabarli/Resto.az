<?php

// Keep legacy T21/T22 installations working, but never print a conflicting origin.
$host = trim((string) env('QR_HOST'));
$legacy = trim((string) env('QR_BASE_URL'));
$origin = $host === '' ? $legacy : 'https://'.$host;

return [
    'qr_host' => $host,
    'qr_base_url' => $legacy !== '' && $legacy !== $origin ? null : $origin,
];
