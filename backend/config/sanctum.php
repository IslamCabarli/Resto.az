<?php

return [
    // Mobile bearer authentication only: no session fallback or optional SPA routes.
    'guard' => [],
    'stateful' => [],
    'routes' => false,
    'expiration' => null,
    'token_prefix' => env('SANCTUM_TOKEN_PREFIX', ''),
];
