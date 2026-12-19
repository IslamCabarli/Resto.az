<?php

namespace App\Policies;

use App\Enums\OrderStatus;
use App\Enums\UserRole;
use App\Models\Order;
use App\Models\RestaurantStaff;
use App\Models\User;

final class OrderPolicy
{
    public function subscribe(User $user, string $restaurant): bool
    {
        return $user->role === UserRole::Staff && (string) $user->restaurant_id === $restaurant
            && RestaurantStaff::query()->join('users', 'users.id', '=', 'restaurant_staff.user_id')
                ->where('users.id', $user->id)->where('users.role', UserRole::Staff->value)
                ->where('users.restaurant_id', $user->restaurant_id)
                ->whereColumn('users.restaurant_id', 'restaurant_staff.restaurant_id')->exists();
    }

    public function review(User $user, Order $order): bool
    {
        return $this->view($user, $order) && $order->status === OrderStatus::Served;
    }

    public function view(User $user, Order $order): bool
    {
        return (int) $order->user_id === (int) $user->getKey();
    }
}
