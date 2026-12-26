<?php

namespace App\Policies;

use App\Enums\RestaurantStaffRole;
use App\Enums\UserRole;
use App\Models\RestaurantStaff;
use App\Models\User;

final class MenuItemPolicy
{
    public function manageMenu(User $user, bool $privileged, ?RestaurantStaff $locked = null): bool
    {
        if ($user->role !== UserRole::Staff || $user->restaurant_id === null) {
            return false;
        }
        $member = $locked ?? RestaurantStaff::query()->where('restaurant_id', $user->restaurant_id)
            ->where('user_id', $user->id)->first();

        return $member && $member->user_id === $user->id && $member->restaurant_id === $user->restaurant_id
            && (! $privileged || in_array($member->role, [RestaurantStaffRole::Owner, RestaurantStaffRole::Manager], true));
    }
}
