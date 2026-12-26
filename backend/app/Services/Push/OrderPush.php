<?php

namespace App\Services\Push;

use App\Enums\UserRole;
use App\Models\Order;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Throwable;

final class OrderPush
{
    public function __construct(private readonly PushProvider $provider) {}

    public function updated(Order $order): void
    {
        if (! $order->wasChanged('status') || ! $this->provider->enabled()) {
            return;
        }
        $owner = (int) $order->user_id;
        DB::afterCommit(function () use ($owner): void {
            try {
                $user = User::query()->find($owner);
                if (! $user || ! $user->phone || $user->role !== UserRole::Guest || $user->restaurant_id !== null || $user->staffRestaurants()->exists()) {
                    return;
                }
                $sessions = $user->tokens()->whereIn('id', DB::table('push_devices')->select('access_token_id'))
                    ->where(fn ($q) => $q->whereNull('expires_at')->orWhere('expires_at', '>', now()))
                    ->pluck('id');
                foreach ($sessions as $session) {
                    $this->provider->orderChanged((int) $session);
                }
            } catch (Throwable) {
                // Best effort only. Do not expose destinations or fail committed transitions.
            }
        });
    }
}
