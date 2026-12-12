<?php

return [
    // The log sender is strictly local-only. A real provider is deliberately not implemented.
    'sms_driver' => env('SMS_DRIVER', 'log'),
];
