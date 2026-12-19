<?php

namespace App\Http\Controllers;

use App\Http\Requests\KitchenChannelRequest;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Broadcast;
use Illuminate\Support\Facades\Gate;
use Symfony\Component\HttpKernel\Exception\AccessDeniedHttpException;
use Throwable;

final class KitchenChannelController
{
    public function __invoke(KitchenChannelRequest $request): JsonResponse
    {
        if (config('broadcasting.default') !== 'reverb') {
            Gate::authorize('kitchen-orders', [explode('.', $request->validated('channel_name'))[1]]);
            abort(503);
        }
        try {
            $driver = Broadcast::connection('reverb');
            $driver->channel('restaurant.{restaurant}.orders', static fn (User $user, string $restaurant): bool => Gate::forUser($user)->allows('kitchen-orders', [$restaurant]), ['guards' => ['sanctum']]);
            $auth = $driver->auth($request);
        } catch (AccessDeniedHttpException) {
            abort(403);
        } catch (Throwable) {
            abort(503);
        }
        abort_unless(is_string($auth['auth'] ?? null), 503);

        return response()->json(['auth' => $auth['auth']], 200, ['Cache-Control' => 'private, no-store']);
    }
}
