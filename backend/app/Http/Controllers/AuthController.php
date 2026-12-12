<?php

namespace App\Http\Controllers;

use App\Http\Requests\Auth\RequestOtpRequest;
use App\Http\Requests\Auth\VerifyOtpRequest;
use App\Http\Resources\UserResource;
use App\Services\Auth\OtpService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;

class AuthController extends Controller
{
    public function requestOtp(RequestOtpRequest $request, OtpService $otp): Response
    {
        $otp->request($request->validated('phone'), (string) $request->ip());

        return response()->noContent()->header('Cache-Control', 'no-store');
    }

    public function verifyOtp(VerifyOtpRequest $request, OtpService $otp): JsonResponse
    {
        $result = $otp->verify($request->validated('phone'), $request->validated('code'), $request->validated('device_name', 'mobile'));

        return response()->json([
            'token' => $result['token'],
            'user' => (new UserResource($result['user']))->resolve($request),
        ])->header('Cache-Control', 'no-store');
    }

    public function logout(Request $request): Response
    {
        $request->user()->currentAccessToken()->delete();

        return response()->noContent()->header('Cache-Control', 'no-store');
    }
}
