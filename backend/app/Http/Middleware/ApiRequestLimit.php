<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Cache\RateLimiter;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;
use Symfony\Component\HttpKernel\Exception\ServiceUnavailableHttpException;
use Symfony\Component\HttpKernel\Exception\TooManyRequestsHttpException;
use Throwable;

/** Coarse IP budget before Sanctum. Existing per-user and OTP limits still apply. */
final class ApiRequestLimit
{
    public function handle(Request $request, Closure $next): Response
    {
        // Use the route template, never raw IDs, QR, phone, bearer or payment values.
        $route = $request->route();
        $operation = $route->methods()[0].' '.$route->uri();
        $maximum = match ($operation) {
            'POST api/v1/auth/otp/request', 'POST api/v1/auth/otp/verify' => 30,
            'GET api/v1/health', 'GET api/v1/tables/resolve', 'POST broadcasting/auth' => 120,
            'PATCH api/v1/me', 'POST api/v1/restaurants/{restaurantId}/reviews' => 60,
            default => 720,
        };
        $secret = (string) config('app.key');
        if ($secret === '') {
            throw new ServiceUnavailableHttpException;
        }
        $key = 'resto:route:'.hash_hmac('sha256', $operation.'|'.$request->ip(), $secret);
        try {
            $limiter = app(RateLimiter::class);
            if ($limiter->hit($key, 60) > $maximum) {
                throw new TooManyRequestsHttpException(max(1, $limiter->availableIn($key)));
            }
        } catch (TooManyRequestsHttpException $exception) {
            throw $exception;
        } catch (Throwable) {
            // Do not continue without enforcement or report underlying cache details.
            throw new ServiceUnavailableHttpException;
        }

        return $next($request);
    }
}
