<?php

namespace App\Policies;

use App\Enums\UserRole;
use App\Models\User;

class UserPolicy
{
    public function view(User $user, User $profile): bool
    {
        return $user->is($profile);
    }

    public function delete(User $user, User $profile): bool
    {
        return $user->is($profile) && $user->role === UserRole::Guest
            && $user->restaurant_id === null && ! $user->staffRestaurants()->exists();
    }

    public function update(User $user, User $profile): bool
    {
        return $user->is($profile);
    }
}
