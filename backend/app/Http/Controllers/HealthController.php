<?php

namespace App\Http\Controllers;

use App\Support\DependencyHealth;
use Illuminate\Http\JsonResponse;
use Symfony\Component\HttpKernel\Exception\ServiceUnavailableHttpException;
use Throwable;

final class HealthController extends Controller
{
    public function __invoke(): JsonResponse
    {
        try {
            DependencyHealth::check();
        } catch (Throwable) {
            // Do not retain connection details in the public exception or its chain.
            throw new ServiceUnavailableHttpException(30);
        }

        $headers = ['Cache-Control' => 'no-store'];
        if (app()->environment('local', 'staging') && config('payments.provider') === 'fake') {
            $headers['X-Resto-Sandbox'] = app()->environment();
        }

        return response()->json(['status' => 'ok'], 200, $headers);
    }
}
