<?php

return [
    'provider' => env('PAYMENT_PROVIDER', 'fake'),
    'webhook_secret' => env('PAYMENT_WEBHOOK_SECRET'),
];
