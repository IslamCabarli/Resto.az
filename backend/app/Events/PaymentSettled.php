<?php

namespace App\Events;

use Illuminate\Contracts\Events\ShouldDispatchAfterCommit;

final readonly class PaymentSettled implements ShouldDispatchAfterCommit
{
    public function __construct(public int $orderId, public int $paymentId) {}
}
