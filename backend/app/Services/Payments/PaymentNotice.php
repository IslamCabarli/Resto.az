<?php

namespace App\Services\Payments;

final readonly class PaymentNotice
{
    public function __construct(public string $sessionId, public int $amountMinor, public string $status) {}
}
