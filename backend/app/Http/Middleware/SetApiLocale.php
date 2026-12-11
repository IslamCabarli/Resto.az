<?php

namespace App\Http\Middleware;

use App\Support\ApiErrors;
use App\Support\ApiLocale;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

final class SetApiLocale
{
    public function handle(Request $request, Closure $next): Response
    {
        if (! ApiLocale::isApi($request)) {
            return $next($request);
        }

        $previousLocale = app()->getLocale();
        $previousFallback = app()->getFallbackLocale();

        try {
            app()->setFallbackLocale(ApiLocale::DEFAULT);
            app()->setLocale(ApiLocale::resolve($request));

            $response = ApiErrors::normalize($next($request), $request);

            return ApiLocale::withHeaders($response, $request);
        } finally {
            // Also restore state in long-lived workers and consecutive test requests.
            app()->setLocale($previousLocale);
            app()->setFallbackLocale($previousFallback);
        }
    }
}
