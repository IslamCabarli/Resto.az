<?php

namespace App\Services\Sms;

use Illuminate\Support\Facades\Log;
use Symfony\Component\HttpKernel\Exception\ServiceUnavailableHttpException;

final class LogSmsSender implements SmsSender
{
    public function send(#[\SensitiveParameter] string $phone, #[\SensitiveParameter] string $code): void
    {
        if (! app()->environment('local')) {
            throw new ServiceUnavailableHttpException;
        }

        // Never pass the phone, OTP, request, exception or other context to the logger.
        Log::info('Local OTP challenge issued.');
    }
}
