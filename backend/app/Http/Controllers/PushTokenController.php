<?php

namespace App\Http\Controllers;

use App\Enums\UserRole;
use App\Services\Push\PushProvider;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\Crypt;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Validator;
use Symfony\Component\HttpKernel\Exception\ConflictHttpException;
use Symfony\Component\HttpKernel\Exception\ServiceUnavailableHttpException;

final class PushTokenController extends Controller
{
    public function store(Request $request, PushProvider $provider): Response
    {
        if (! $provider->enabled()) {
            throw new ServiceUnavailableHttpException;
        }
        // Validate the original JSON, not trimmed input, URL parameters or a merged form.
        $body = $request->isJson() ? json_decode($request->getContent(), true, 8) : null;
        $data = Validator::make(['registration' => $body], [
            'registration' => ['required', 'array:platform,device_token'],
            'registration.platform' => ['required', 'string', 'in:android,ios'],
            'registration.device_token' => ['bail', 'required', 'string', 'min:16', 'max:4096', 'regex:/\A[!-~]+\z/'],
        ])->validate()['registration'];

        try {
            DB::transaction(function () use ($request, $data): void {
                $session = $this->lockSession($request);
                $token = $data['device_token'];
                // Upsert only by the authenticated session. A unique fingerprint
                // collision with any other session must never transfer ownership.
                DB::table('push_devices')->updateOrInsert(['access_token_id' => $session], [
                    'platform' => $data['platform'],
                    'fingerprint' => hash_hmac('sha256', 'push:'.$token, (string) config('app.key')),
                    'encrypted_token' => Crypt::encryptString($token),
                    'updated_at' => now(),
                ]);
            }, attempts: 3);
        } catch (UniqueConstraintViolationException) {
            throw new ConflictHttpException;
        }

        return response()->noContent()->header('Cache-Control', 'no-store');
    }

    public function destroy(Request $request): Response
    {
        DB::transaction(function () use ($request): void {
            DB::table('push_devices')->where('access_token_id', $this->lockSession($request))->delete();
        }, attempts: 3);

        return response()->noContent()->header('Cache-Control', 'no-store');
    }

    private function lockSession(Request $request): int
    {
        $actor = $request->user();
        $user = $actor->lockProfile();
        abort_unless($user->role === UserRole::Guest && $user->restaurant_id === null && ! $user->staffRestaurants()->exists(), 403);
        $token = $actor->currentAccessToken();
        abort_unless($token && $user->tokens()->whereKey($token->getKey())->lockForUpdate()->first(), 401);

        return (int) $token->getKey();
    }
}
