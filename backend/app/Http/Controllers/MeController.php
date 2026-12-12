<?php

namespace App\Http\Controllers;

use App\Http\Requests\Auth\UpdateMeRequest;
use App\Http\Resources\UserResource;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Gate;

class MeController extends Controller
{
    public function show(Request $request): JsonResponse
    {
        Gate::authorize('view', $request->user());

        return (new UserResource($request->user()))->response()->header('Cache-Control', 'no-store');
    }

    public function update(UpdateMeRequest $request): JsonResponse
    {
        $user = $request->user();
        $user->update($request->validated());

        return (new UserResource($user))->response()->header('Cache-Control', 'no-store');
    }
}
