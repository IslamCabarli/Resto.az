<?php

namespace Database\Seeders;

use App\Enums\UserRole;
use App\Models\User;
use Illuminate\Database\Seeder;
use LogicException;

class AuthDemoSeeder extends Seeder
{
    public function run(): void
    {
        if (! app()->environment('local')) {
            throw new LogicException('Auth demo seeding is local-only.');
        }

        // Never promote an existing row, even if the demo phone is already in use.
        User::query()->where('phone', '+994500000001')->firstOr(fn (): User => User::forceCreate([
            'phone' => '+994500000001',
            'name' => 'Demo admin',
            'locale' => 'az',
            'role' => UserRole::Admin,
        ]));
        // RestaurantDemoSeeder creates staff only after their demo restaurants exist.
    }
}
