<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

// Only sandbox operations exist today. Recheck at request time even for cached routes.
final class SandboxPayments
{
    public function handle(Request $request, Closure $next): Response
    {
        abort_unless(app()->environment('local', 'staging', 'testing'), 404);

        return $next($request);
    }
}
