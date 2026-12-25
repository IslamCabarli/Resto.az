<?php

// Native clients use bearer tokens. Browser access is opt-in, never credentialed.
$origins = array_map('trim', explode(',', (string) env('CORS_ALLOWED_ORIGINS')));

$allowed = array_values(array_filter($origins, static fn (string $origin): bool => ! str_contains($origin, '*') && preg_match('~\Ahttps?://[a-zA-Z0-9.-]+(?::[0-9]{1,5})?\z~', $origin)));

return [
    // With no browser clients, leave native response headers untouched.
    'paths' => $allowed === [] ? [] : ['api/*', 'broadcasting/auth'],
    'allowed_methods' => ['GET', 'HEAD', 'POST', 'PATCH', 'DELETE', 'OPTIONS'],
    'allowed_origins' => $allowed,
    'allowed_origins_patterns' => [],
    'allowed_headers' => ['Accept', 'Accept-Language', 'Authorization', 'Content-Type', 'Idempotency-Key'],
    'exposed_headers' => ['Content-Language', 'Retry-After'],
    'max_age' => 0,
    'supports_credentials' => false,
];
