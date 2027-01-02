<?php

namespace App\Services\Auth;

use App\Models\OtpCode;
use App\Models\User;
use App\Services\Sms\SmsSender;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\ValidationException;

final class OtpService
{
    private const LOCAL_CODE = '123456';

    private const MAX_ATTEMPTS = 5;

    public function __construct(
        private readonly OtpRateLimiter $limiter,
        private readonly SmsSender $sender,
    ) {}

    public function request(#[\SensitiveParameter] string $phone, #[\SensitiveParameter] string $ip): void
    {
        $this->limiter->admit($phone, $ip);
        $this->limiter->forPhone($phone, function () use ($phone): void {
            $reviewCode = $this->reviewCodeForPhone($phone);
            $code = $reviewCode ?? $this->generateCode();
            $hash = Hash::make($code);

            DB::transaction(function () use ($phone, $code, $hash, $reviewCode): void {
                OtpCode::query()->where('phone', $phone)->latest('id')->lockForUpdate()->first();
                OtpCode::query()->where('phone', $phone)->whereNull('consumed_at')->update(['consumed_at' => now()]);
                OtpCode::query()->create([
                    'phone' => $phone,
                    'code_hash' => $hash,
                    'expires_at' => now()->addMinutes(5),
                    'attempts' => 0,
                ]);

                if ($reviewCode !== null) {
                    return;
                }

                // Failures must roll back this challenge and preserve the preceding one.
                // The sandbox log driver emits a redacted event, never the actual code.
                $this->sender->send($phone, $code);
            });
        });
    }

    /** @return array{token: string, user: User} */
    public function verify(#[\SensitiveParameter] string $phone, #[\SensitiveParameter] string $code, string $deviceName): array
    {
        $result = $this->limiter->forPhone($phone, fn (): ?array => DB::transaction(function () use ($phone, $code, $deviceName): ?array {
            $challenge = OtpCode::query()->where('phone', $phone)->latest('id')->lockForUpdate()->first();

            if ($challenge === null || $challenge->consumed_at !== null
                || $challenge->expires_at->lessThanOrEqualTo(now()) || $challenge->attempts >= self::MAX_ATTEMPTS) {
                return null;
            }

            $challenge->attempts++;
            $valid = (app()->environment('local') || $code !== self::LOCAL_CODE)
                && Hash::check($code, $challenge->code_hash);
            $challenge->save();

            if (! $valid) {
                // Return a failure marker: throwing here would ROLL BACK the attempt count.
                return null;
            }

            // No user lookup or creation is allowed until a valid challenge is proven.
            $user = User::query()->firstOrCreate(['phone' => $phone]);
            $token = $user->createToken($deviceName)->plainTextToken;
            $challenge->consumed_at = now();
            $challenge->save();

            return ['token' => $token, 'user' => $user->refresh()];
        }));

        if ($result === null) {
            // Native field errors survive the existing API error normalizer, after COMMIT.
            throw ValidationException::withMessages(['code' => [__('auth.otp_invalid')]]);
        }

        return $result;
    }

    private function generateCode(): string
    {
        if (app()->environment('local')) {
            return self::LOCAL_CODE;
        }

        do {
            $code = str_pad((string) random_int(0, 999999), 6, '0', STR_PAD_LEFT);
        } while ($code === self::LOCAL_CODE);

        return $code;
    }

    private function reviewCodeForPhone(#[\SensitiveParameter] string $phone): ?string
    {
        $reviewPhone = config('otp.review_phone');
        $reviewCode = config('otp.review_code');

        if (! is_string($reviewPhone) || ! is_string($reviewCode)) {
            return null;
        }

        if (preg_match('/^\+994[1-9]\d{8}$/', $reviewPhone) !== 1
            || preg_match('/^\d{6}$/', $reviewCode) !== 1
            || $reviewCode === self::LOCAL_CODE) {
            return null;
        }

        return hash_equals($reviewPhone, $phone) ? $reviewCode : null;
    }
}
