<?php

return [
    'sms_driver' => env('SMS_DRIVER', env('APP_ENV') === 'local' ? 'log' : 'none'),
    'sender_id' => env('SMS_SENDER_ID'),
    'api_key' => env('SMS_API_KEY'),
    'allowlist' => env('SMS_ALLOWLIST'),
    'review_phone' => env('REVIEW_OTP_PHONE'),
    'review_code' => env('REVIEW_OTP_CODE'),
];
