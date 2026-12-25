<?php

namespace App\Services\Payments;

interface PaymentProvider extends WebhookVerifier
{
    public function name(): string;

    public function createSession(int $orderId, int $amountMinor, string $method, string $key): string;

    // Unknown references return null; a status lookup never applies a settlement.
    public function status(#[\SensitiveParameter] string $sessionId): ?PaymentNotice;

    public function refund(string $sessionId, int $amountMinor): PaymentNotice;
}
