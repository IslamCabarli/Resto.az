<?php

namespace App\Services\Payments;

use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Symfony\Component\HttpKernel\Exception\ServiceUnavailableHttpException;

final class FakeProvider implements PaymentProvider
{
    private function requireSandbox(): void
    {
        abort_unless(app()->environment('local', 'staging', 'testing') && config('payments.provider') === 'fake', 404);
    }

    public function status(#[\SensitiveParameter] string $sessionId): ?PaymentNotice
    {
        $this->requireSandbox();
        if (! Str::isUuid($sessionId)) {
            return null;
        }
        $payment = DB::table('payments')->where('provider', 'fake')->where('provider_ref', strtolower($sessionId))
            ->first(['provider_ref', 'amount_minor', 'status']);

        return $payment ? new PaymentNotice($payment->provider_ref, (int) $payment->amount_minor, $payment->status) : null;
    }

    public function name(): string
    {
        $this->requireSandbox();

        return 'fake';
    }

    public function createSession(int $orderId, int $amountMinor, string $method, string $key): string
    {
        $this->requireSandbox();

        return (string) Str::uuid();
    }

    public function verifyWebhook(#[\SensitiveParameter] string $raw, #[\SensitiveParameter] string $signature): PaymentNotice
    {
        $this->requireSandbox();
        $secret = config('payments.webhook_secret');
        if (! is_string($secret) || strlen($secret) < 32) {
            throw new ServiceUnavailableHttpException;
        }
        abort_unless(hash_equals(hash_hmac('sha256', $raw, $secret), $signature), 401);
        $body = json_decode($raw, true);
        abort_unless(is_array($body) && count($body) === 4 && ($body['currency'] ?? null) === 'AZN'
            && is_int($body['amount_minor'] ?? null) && $body['amount_minor'] >= 0
            && is_string($body['session_id'] ?? null) && Str::isUuid($body['session_id'])
            && in_array($body['status'] ?? null, ['succeeded', 'failed', 'refunded'], true), 422);

        return new PaymentNotice(strtolower($body['session_id']), $body['amount_minor'], $body['status']);
    }

    public function refund(string $sessionId, int $amountMinor): PaymentNotice
    {
        $this->requireSandbox();

        return new PaymentNotice($sessionId, $amountMinor, 'refunded');
    }
}
