<?php

namespace App\Services\Sms;

interface SmsSender
{
    public function send(#[\SensitiveParameter] string $phone, #[\SensitiveParameter] string $code): void;
}
