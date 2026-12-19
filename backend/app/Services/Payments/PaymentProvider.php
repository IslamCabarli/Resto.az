<?php

namespace App\Services\Payments;

interface PaymentProvider
{
    public function name(): string;

    public function createSession(int $orderId, int $amountMinor, string $method, string $key): string;

    public function verifyWebhook(#[\SensitiveParameter] string $raw, #[\SensitiveParameter] string $signature): PaymentNotice;

    public function refund(string $sessionId, int $amountMinor): PaymentNotice;
}
