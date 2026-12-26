<?php

namespace App\Http\Controllers;

use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\DB;
use Symfony\Component\HttpKernel\Exception\ServiceUnavailableHttpException;
use Throwable;

final class HealthController extends Controller
{
    public function __invoke(): JsonResponse
    {
        try {
            DB::connection()->select('SELECT 1');
        } catch (Throwable) {
            // Do not retain connection details in the public exception or its chain.
            throw new ServiceUnavailableHttpException;
        }

        $headers = ['Cache-Control' => 'no-store'];
        if (app()->environment('local', 'staging') && config('payments.provider') === 'fake') {
            $headers['X-Resto-Sandbox'] = app()->environment();
        }

        return response()->json(['status' => 'ok'], 200, $headers);
    }
}
