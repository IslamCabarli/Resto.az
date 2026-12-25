<?php

namespace App\Services\Payments;

// The driver authenticates the exact payload before returning a normalized event.
interface WebhookVerifier
{
    public function verifyWebhook(#[\SensitiveParameter] string $raw, #[\SensitiveParameter] string $signature): PaymentNotice;
}
