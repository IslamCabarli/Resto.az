<?php

namespace App\Services\Sms;

use Symfony\Component\HttpKernel\Exception\ServiceUnavailableHttpException;

final class NoneSmsProvider implements SmsProvider
{
    public function send(#[\SensitiveParameter] string $phone, #[\SensitiveParameter] string $code): never
    {
        throw new ServiceUnavailableHttpException;
    }
}
