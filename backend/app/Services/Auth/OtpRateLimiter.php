<?php

namespace App\Services\Auth;

use Closure;
use Illuminate\Cache\RateLimiter;
use Illuminate\Contracts\Cache\Factory;
use Symfony\Component\HttpKernel\Exception\ServiceUnavailableHttpException;
use Symfony\Component\HttpKernel\Exception\TooManyRequestsHttpException;
use Throwable;

final class OtpRateLimiter
{
    private const REQUEST_LIMIT = 3;

    private const WINDOW_SECONDS = 600;

    public function __construct(private readonly Factory $cache) {}

    public function admit(#[\SensitiveParameter] string $phone, #[\SensitiveParameter] string $ip): void
    {
        $keys = [$this->key('phone', $phone), $this->key('ip', $ip)];
        sort($keys, SORT_STRING);

        // Both quotas are checked and charged while BOTH distributed locks are held.
        // Keep this section short: hashing OTPs, DB work and sending happen afterwards.
        try {
            $this->withLocks(array_map(fn (string $key): string => $key.':admission', $keys), 10, function () use ($keys): void {
                $limiter = new RateLimiter($this->cache->store());
                $retryAfter = 0;

                foreach ($keys as $key) {
                    if ($limiter->tooManyAttempts($key, self::REQUEST_LIMIT)) {
                        $retryAfter = max($retryAfter, $limiter->availableIn($key), 1);
                    }
                }

                if ($retryAfter > 0) {
                    throw new TooManyRequestsHttpException($retryAfter);
                }

                foreach ($keys as $key) {
                    $limiter->hit($key, self::WINDOW_SECONDS);
                }
            });
        } catch (TooManyRequestsHttpException|ServiceUnavailableHttpException $exception) {
            throw $exception;
        } catch (Throwable) {
            // Cache read/write failures after lock acquisition must also fail closed.
            throw new ServiceUnavailableHttpException;
        }
    }

    public function forPhone(#[\SensitiveParameter] string $phone, Closure $callback): mixed
    {
        // Also serializes first-ever requests (there is no DB row to lock yet),
        // resends and verifies. DB row locks remain authoritative inside transactions.
        return $this->withLocks([$this->key('phone', $phone).':challenge'], 30, $callback);
    }

    private function key(string $kind, #[\SensitiveParameter] string $value): string
    {
        $secret = (string) config('app.key');

        if ($secret === '') {
            throw new ServiceUnavailableHttpException;
        }

        return 'otp:'.$kind.':'.hash_hmac('sha256', $value, $secret);
    }

    /** @param list<string> $keys */
    private function withLocks(array $keys, int $leaseSeconds, Closure $callback): mixed
    {
        $locks = [];

        try {
            foreach ($keys as $key) {
                try {
                    $lock = $this->cache->store()->lock($key, $leaseSeconds);
                    $lock->block(2);
                    $locks[] = $lock;
                } catch (Throwable) {
                    // Lock timeout/unavailable cache must never admit an unprotected request.
                    throw new ServiceUnavailableHttpException;
                }
            }

            return $callback();
        } finally {
            foreach (array_reverse($locks) as $lock) {
                $lock->release();
            }
        }
    }
}
