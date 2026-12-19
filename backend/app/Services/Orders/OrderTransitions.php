<?php

namespace App\Services\Orders;

use App\Enums\OrderStatus;
use Symfony\Component\HttpKernel\Exception\ConflictHttpException;

final class OrderTransitions
{
    // The caller must authorize the actor; never use request input as the
    // kitchen flag. This class enforces legal edges, not restaurant membership.
    public function assertAllowed(OrderStatus $from, OrderStatus $to, bool $kitchen = false): void
    {
        $allowed = match ($from) {
            OrderStatus::Created => [OrderStatus::Paid, OrderStatus::Cancelled],
            OrderStatus::Paid => [OrderStatus::Accepted, OrderStatus::Cancelled, OrderStatus::Refunded],
            OrderStatus::Accepted => [OrderStatus::Preparing, OrderStatus::Refunded, ...($kitchen ? [OrderStatus::Cancelled] : [])],
            OrderStatus::Preparing => [OrderStatus::Ready],
            OrderStatus::Ready => [OrderStatus::Served],
            OrderStatus::Served, OrderStatus::Cancelled, OrderStatus::Refunded => [],
        };
        if (! in_array($to, $allowed, true) || ($kitchen && in_array($to, [OrderStatus::Paid, OrderStatus::Refunded], true))) {
            throw new ConflictHttpException;
        }
    }
}
