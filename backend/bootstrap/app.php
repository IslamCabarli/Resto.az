<?php

use App\Http\Controllers\KitchenChannelController;
use App\Http\Controllers\TableLinkController;
use App\Http\Middleware\ApiRequestLimit;
use App\Http\Middleware\SandboxPayments;
use App\Http\Middleware\SetApiLocale;
use App\Support\ApiErrors;
use App\Support\ApiLocale;
use Illuminate\Contracts\Auth\Middleware\AuthenticatesRequests;
use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;
use Symfony\Component\HttpFoundation\Response;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        api: __DIR__.'/../routes/api.php',
        commands: __DIR__.'/../routes/console.php',
        health: '/up',
        apiPrefix: 'api/v1',
        then: static function (): void {
            // Preserve Laravel's native maintenance-exempt health action.
            Route::getRoutes()->get('GET')['up']->middleware('throttle:120,1,framework-health');
            Route::middleware('throttle:120,1,table-links')->controller(TableLinkController::class)->group(function (): void {
                Route::get('/t/{token}', 'fallback');
                Route::get('/.well-known/assetlinks.json', 'android');
                Route::get('/.well-known/apple-app-site-association', 'apple');
            });
            foreach (['privacy', 'terms'] as $page) {
                Route::view('/'.$page, 'legal', ['page' => $page])->middleware('throttle:60,1,legal');
            }
            Route::post('/broadcasting/auth', KitchenChannelController::class)->middleware(['api', 'auth:sanctum', 'throttle:kitchen-channel']);
        },
    )
    ->withMiddleware(function (Middleware $middleware): void {
        $middleware->prepend(SetApiLocale::class);
        // nginx hands FPM the peer's REMOTE_ADDR. No forwarded headers are trusted.
        $middleware->trustProxies(at: [], headers: 0);
        $middleware->api(prepend: ApiRequestLimit::class);
        // Count even rejected bearer attempts, but never expose hidden production routes.
        $middleware->prependToPriorityList(AuthenticatesRequests::class, ApiRequestLimit::class);
        $middleware->prependToPriorityList(ApiRequestLimit::class, SandboxPayments::class);
        $middleware->redirectGuestsTo(
            fn (Request $request) => ApiLocale::isApi($request) ? null : route('login'),
        );
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        $exceptions->shouldRenderJsonWhen(
            fn (Request $request) => ApiLocale::isApi($request) || $request->expectsJson(),
        );
        $exceptions->render(
            fn (Throwable $exception, Request $request) => ApiErrors::render($exception, $request),
        );
        $exceptions->respond(
            fn (Response $response, Throwable $exception, Request $request) => ApiErrors::finalize($response, $exception, $request),
        );
        $exceptions->report(fn (Throwable $exception) => ApiErrors::report($exception));
    })->create();
