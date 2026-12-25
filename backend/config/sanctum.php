<?php

return [
    // Mobile bearer authentication only: no session fallback or optional SPA routes.
    'guard' => [],
    'stateful' => array_values(array_filter(array_map('trim', explode(',', (string) env('SANCTUM_STATEFUL_DOMAINS'))))),
    'routes' => false,
    'expiration' => null,
    'token_prefix' => env('SANCTUM_TOKEN_PREFIX', ''),
];
