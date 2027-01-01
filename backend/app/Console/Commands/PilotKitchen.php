<?php

namespace App\Console\Commands;

use App\Enums\UserRole;
use App\Models\User;
use App\Services\Auth\OtpRateLimiter;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;
use RuntimeException;
use Throwable;

final class PilotKitchen extends Command
{
    protected $signature = 'pilot:kitchen {restaurant} {--create : Provision a NEW reserved synthetic identity}';

    protected $description = 'Verify a staging kitchen assignment or create a new one; never promote existing accounts';

    public function handle(OtpRateLimiter $limiter): int
    {
        $id = (string) $this->argument('restaurant');
        if (! preg_match('/\A[1-9][0-9]{0,18}\z/', $id) || (string) (int) $id !== $id) {
            return self::INVALID;
        }
        $list = config('otp.allowlist');
        if (! app()->environment('staging') || config('payments.provider') !== 'fake'
            || config('otp.sms_driver') !== 'telegram' || ! is_string($list) || trim($list) === ''
            || ! $this->input->isInteractive()) {
            $this->error('Requires interactive staging, fake payments, Telegram and a restricted test list.');

            return self::FAILURE;
        }

        try {
            $phone = $this->secret('Reserved synthetic phone (+994...)', false);
            if (! is_string($phone) || ! preg_match('/\A\+994[1-9][0-9]{8}\z/', $phone)
                || ! in_array($phone, array_map('trim', explode(',', $list)), true)) {
                throw new RuntimeException;
            }
            $create = (bool) $this->option('create');
            if ($create && ! $this->confirm("Create a new kitchen-only test user for restaurant {$id}?")) {
                return self::FAILURE;
            }
            $limiter->forPhone($phone, fn () => $this->verifyOrCreate((int) $id, $phone, $create));
            $this->info($create ? 'Kitchen test identity created and verified.' : 'Kitchen assignment verified.');

            return self::SUCCESS;
        } catch (Throwable) {
            // SQL exceptions can include a bound phone. Do not output or report them here.
            $this->error('Check the restricted test identity, restaurant and membership. Never reuse a customer account.');

            return self::FAILURE;
        }
    }

    private function verifyOrCreate(int $id, #[\SensitiveParameter] string $phone, bool $create): void
    {
        DB::transaction(function () use ($id, $phone, $create): void {
            DB::table('restaurants')->where('id', $id)->where('status', 'active')->lockForUpdate()->sole(['id']);
            $user = User::query()->where('phone', $phone)->lockForUpdate()->first();
            if ($create && ! $user) {
                // Do not let a challenge requested before provisioning acquire staff privileges.
                if (DB::table('otp_codes')->where('phone', $phone)->whereNull('consumed_at')->where('expires_at', '>', now())->exists()) {
                    throw new RuntimeException;
                }
                $user = new User;
                $user->phone = $phone;
                $user->role = UserRole::Staff;
                $user->restaurant_id = $id;
                $user->saveOrFail();
                $user->staffRestaurants()->attach($id, ['role' => 'kitchen']);
                $user->refresh();
            } elseif ($create || ! $user) {
                throw new RuntimeException;
            }
            $membership = DB::table('restaurant_staff')->where('user_id', $user->id)->lockForUpdate()->sole();
            if ($user->role !== UserRole::Staff || $user->restaurant_id !== $id
                || $membership->restaurant_id !== $id || $membership->role !== 'kitchen') {
                throw new RuntimeException;
            }
        });
    }
}
