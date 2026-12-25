<?php

namespace App\Http\Controllers;

use App\Http\Requests\Auth\UpdateMeRequest;
use App\Http\Resources\CouponResource;
use App\Http\Resources\LoyaltyResource;
use App\Http\Resources\UserResource;
use App\Services\Auth\DeleteAccount;
use App\Services\Orders\Loyalty;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Gate;

class MeController extends Controller
{
    public function show(Request $request): JsonResponse
    {
        Gate::authorize('view', $request->user());

        return (new UserResource($request->user()))->response()->header('Cache-Control', 'no-store');
    }

    public function loyalty(Request $request, Loyalty $loyalty): JsonResponse
    {
        Gate::authorize('view', $request->user());

        return (new LoyaltyResource($loyalty->count($request->user())))->response()->header('Cache-Control', 'no-store');
    }

    public function coupons(Request $request): JsonResponse
    {
        Gate::authorize('view', $request->user());
        $rows = DB::table('coupons')->where('user_id', $request->user()->id)
            ->orderByDesc('id')->get(['id', 'amount_minor', 'status', 'expires_at']);
        $at = CarbonImmutable::now();
        $coupons = $rows->map(fn ($row) => (new CouponResource($row, $at))->resolve($request));

        return response()->json(['data' => $coupons])->header('Cache-Control', 'no-store');
    }

    public function destroy(Request $request, DeleteAccount $deletion): Response
    {
        $deletion->execute($request->user());

        return response()->noContent()->header('Cache-Control', 'no-store');
    }

    public function update(UpdateMeRequest $request): JsonResponse
    {
        $user = DB::transaction(function () use ($request) {
            $profile = $request->user()->lockProfile(exclusive: true);
            $profile->update($request->validated());

            return $profile;
        });

        return (new UserResource($user))->response()->header('Cache-Control', 'no-store');
    }
}
