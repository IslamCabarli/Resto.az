<?php

namespace App\Support;

use Illuminate\Auth\AuthenticationException;
use Illuminate\Http\Exceptions\HttpResponseException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;
use Illuminate\Validation\ValidationException;
use Symfony\Component\HttpFoundation\Response;
use Symfony\Component\HttpKernel\Exception\HttpExceptionInterface;
use Throwable;

final class ApiErrors
{
    private const RESPONSE_ATTRIBUTE = '_resto_api_error_response';

    public static function render(Throwable $exception, Request $request): ?JsonResponse
    {
        if (! ApiLocale::isApi($request) || $exception instanceof HttpResponseException) {
            return null;
        }

        return self::response(
            $request,
            self::status($exception),
            $exception instanceof ValidationException ? $exception->errors() : [],
            $exception instanceof HttpExceptionInterface ? $exception->getHeaders() : [],
        );
    }

    public static function finalize(Response $response, Throwable $exception, Request $request): Response
    {
        if (! ApiLocale::isApi($request)) {
            return $response;
        }

        // Laravel prepares exceptions before render callbacks. Its final hook also
        // covers Responsable, custom render methods and HttpResponseException.
        // Preserve their real status (including successful explicit responses).
        if ($response->getStatusCode() >= 400) {
            $response = self::response(
                $request,
                $response->getStatusCode(),
                $exception instanceof ValidationException ? $exception->errors() : [],
                $response->headers->all(),
            );
        }

        return ApiLocale::withHeaders($response, $request);
    }

    public static function normalize(Response $response, Request $request): Response
    {
        // Route::run catches HttpResponseException itself, before the exception
        // handler. Normalize those error responses without losing their status.
        // Responses built by this helper retain genuine FormRequest field errors.
        if (ApiLocale::isApi($request) && $response->getStatusCode() >= 400
            && $request->attributes->get(self::RESPONSE_ATTRIBUTE) !== $response) {
            return self::response($request, $response->getStatusCode(), [], $response->headers->all());
        }

        return $response;
    }

    public static function report(Throwable $exception): ?bool
    {
        if (! app()->bound('request') || ! ApiLocale::isApi(request())) {
            return null;
        }

        // Do not pass the exception, request, URL, user or submitted values to logs.
        if (self::status($exception) >= 500) {
            SentrySignal::capture('api');
        }
        Log::error('API request failed.', [
            'code' => self::code(self::status($exception)),
            'status' => self::status($exception),
        ]);

        return false;
    }

    private static function status(Throwable $exception): int
    {
        return match (true) {
            $exception instanceof ValidationException => $exception->status,
            $exception instanceof AuthenticationException => 401,
            $exception instanceof HttpExceptionInterface => $exception->getStatusCode(),
            default => 500,
        };
    }

    private static function code(int $status): string
    {
        return match ($status) {
            400 => 'bad_request',
            401 => 'unauthenticated',
            403 => 'forbidden',
            404 => 'not_found',
            405 => 'method_not_allowed',
            409 => 'conflict',
            422 => 'validation_failed',
            429 => 'rate_limited',
            503 => 'service_unavailable',
            default => $status >= 500 ? 'server_error' : 'http_error',
        };
    }

    /**
     * @param  array<string, array<int, string>>  $errors
     * @param  array<string, string|array<int, string>>  $headers
     */
    private static function response(Request $request, int $status, array $errors, array $headers): JsonResponse
    {
        $code = self::code($status);
        $key = 'api.'.$code;
        $translator = app('translator');
        $message = $translator->get($key, [], ApiLocale::resolve($request), false);

        if ($message === $key) {
            $message = $translator->get($key, [], ApiLocale::DEFAULT, false);
        }

        // Carry protocol headers, never exception-specific debug data or cookies.
        $headers = array_intersect_key(array_change_key_case($headers), array_flip([
            'allow', 'retry-after', 'www-authenticate', 'vary',
            'content-range', 'accept-ranges',
            'x-ratelimit-limit', 'x-ratelimit-remaining', 'x-ratelimit-reset',
        ]));
        $headers['Cache-Control'] = 'no-store';

        $response = response()->json([
            'code' => $code,
            'message' => $message,
            'errors' => (object) $errors,
        ], $status, $headers);
        $request->attributes->set(self::RESPONSE_ATTRIBUTE, $response);

        return $response;
    }
}
