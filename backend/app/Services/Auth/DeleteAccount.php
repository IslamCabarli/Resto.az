<?php

namespace App\Services\Auth;

use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Gate;

final class DeleteAccount
{
    public function __construct(private readonly OtpRateLimiter $locks) {}

    public function execute(User $actor): void
    {
        abort_unless(is_string($actor->phone) && $actor->phone !== '', 401);
        // The same lock as OTP issuance/verification prevents a challenge or token
        // from surviving a concurrent deletion. Never touch a replacement account.
        $this->locks->forPhone($actor->phone, function () use ($actor): void {
            DB::transaction(function () use ($actor): void {
                $user = $actor->lockProfile(exclusive: true);
                Gate::forUser($user)->authorize('delete', $user);
                $token = $actor->currentAccessToken();
                abort_unless($token && $user->tokens()->whereKey($token->getKey())->lockForUpdate()->first(), 401);

                // Avoid removing kitchen notes while a ticket is in service or
                // a pending payment could still activate it. Do not cancel or refund.
                $orders = DB::table('orders')->where('user_id', $user->id);
                $open = (clone $orders)->whereIn('status', ['created', 'paid', 'accepted', 'preparing', 'ready'])
                    ->orderBy('id')->lockForUpdate()->get(['id', 'status']);
                abort_if($open->contains(fn ($order) => $order->status !== 'created')
                    || DB::table('payments')->whereIn('order_id', (clone $orders)->select('id'))
                        ->where('status', 'pending')->exists(), 409);

                DB::table('order_items')->whereIn('order_id', (clone $orders)->select('id'))->whereNotNull('note')->update(['note' => null]);
                $orders->whereNotNull('note')->update(['note' => null]);
                DB::table('reviews')->where('user_id', $user->id)->update(['text' => null]);
                DB::table('otp_codes')->where('phone', $user->phone)->delete();
                DB::table('sessions')->where('user_id', $user->id)->delete();
                if ($user->email !== null) {
                    DB::table('password_reset_tokens')->where('email', $user->email)->delete();
                }
                $user->tokens()->delete();
                // Keep the internal foreign key for immutable accounting records.
                $user->forceFill([
                    'phone' => null, 'name' => null, 'email' => null,
                    'email_verified_at' => null, 'password' => null, 'remember_token' => null,
                    'locale' => 'az',
                ])->saveOrFail();
            }, attempts: 3);
        });
    }
}
