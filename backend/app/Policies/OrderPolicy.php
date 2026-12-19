<?php

namespace App\Policies;

use App\Enums\OrderStatus;
use App\Models\Order;
use App\Models\User;

final class OrderPolicy
{
    public function review(User $user, Order $order): bool
    {
        return $this->view($user, $order) && $order->status === OrderStatus::Served;
    }

    public function view(User $user, Order $order): bool
    {
        return (int) $order->user_id === (int) $user->getKey();
    }
}
