<?php

// Keep legacy T21/T22 installations working, but never print a conflicting origin.
$host = trim((string) env('QR_HOST'));
$legacy = trim((string) env('QR_BASE_URL'));
$origin = $host === '' ? $legacy : 'https://'.$host;

return [
    'qr_host' => $host,
    'android_package_id' => env('ANDROID_PACKAGE_ID'),
    'android_signing_sha256' => env('ANDROID_SIGNING_SHA256'),
    'ios_team_id' => env('IOS_TEAM_ID'),
    'ios_bundle_id' => env('IOS_BUNDLE_ID'),
    'play_store_url' => env('PLAY_STORE_URL'),
    'app_store_url' => env('APP_STORE_URL'),
    'qr_base_url' => $legacy !== '' && $legacy !== $origin ? null : $origin,
];
