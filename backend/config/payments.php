<?php

return [
    // T15 compatibility for existing private environments. An explicit new setting wins.
    'provider' => env('PAYMENT_DRIVER', env('PAYMENT_PROVIDER', env('APP_ENV') === 'local' ? 'fake' : 'none')),
    'webhook_secret' => env('PAYMENT_WEBHOOK_SECRET'),
];
