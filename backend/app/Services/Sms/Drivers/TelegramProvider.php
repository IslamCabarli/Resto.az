<?php

namespace App\Services\Sms\Drivers;

use App\Services\Sms\SmsProvider;
use Illuminate\Support\Facades\Http;
use Symfony\Component\HttpKernel\Exception\ServiceUnavailableHttpException;
use Throwable;

final class TelegramProvider implements SmsProvider
{
    public function send(#[\SensitiveParameter] string $phone, #[\SensitiveParameter] string $code): void
    {
        if (! app()->environment('staging')) {
            throw new ServiceUnavailableHttpException;
        }

        if (! preg_match('/\A\+994[1-9][0-9]{8}\z/', $phone)
            || ! preg_match('/\A[0-9]{6}\z/', $code)) {
            throw new ServiceUnavailableHttpException;
        }

        $token = config('otp.api_key');
        $chatId = config('otp.sender_id');
        if (! is_string($token) || ! preg_match('/\A[0-9]+:[A-Za-z0-9_-]{20,}\z/', $token)
            || ! is_string($chatId) || ! preg_match('/\A-?[1-9][0-9]{4,19}\z/', $chatId)) {
            throw new ServiceUnavailableHttpException;
        }

        if (! $this->isAllowedPhone($phone)) {
            throw new ServiceUnavailableHttpException;
        }

        $text = "Resto Staging OTP\nPhone: {$phone}\nCode: {$code}\nExpires: 5 min";

        try {
            $response = Http::connectTimeout(3)
                ->timeout(5)
                ->acceptJson()
                ->asJson()
                ->post("https://api.telegram.org/bot{$token}/sendMessage", [
                    'chat_id' => $chatId,
                    'text' => $text,
                    'disable_web_page_preview' => true,
                ]);
        } catch (Throwable) {
            throw new ServiceUnavailableHttpException;
        }

        if (! $response->successful() || $response->json('ok') !== true) {
            throw new ServiceUnavailableHttpException;
        }
    }

    private function isAllowedPhone(#[\SensitiveParameter] string $phone): bool
    {
        $raw = config('otp.allowlist');
        if (! is_string($raw) || trim($raw) === '') {
            return true;
        }

        $allowed = array_values(array_filter(
            array_map('trim', explode(',', $raw)),
            static fn (string $entry): bool => $entry !== '',
        ));

        return in_array($phone, $allowed, true);
    }
}
