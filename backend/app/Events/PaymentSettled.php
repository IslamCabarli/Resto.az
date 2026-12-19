<?php

namespace App\Events;

use App\Models\Order;
use Illuminate\Contracts\Events\ShouldDispatchAfterCommit;

final readonly class PaymentSettled implements ShouldDispatchAfterCommit
{
    public int $orderId;

    public function __construct(public Order $order, public int $paymentId)
    {
        $this->orderId = $order->id;
    }
}
