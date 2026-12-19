<?php

namespace App\Http\Controllers;

use App\Http\Requests\PayOrderRequest;
use App\Http\Resources\PaymentSessionResource;
use App\Services\Payments\Payments;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

final class PaymentController extends Controller
{
    public function pay(PayOrderRequest $request, Payments $payments, string $orderId): JsonResponse
    {
        $session = $payments->open($request->user(), $orderId, $request->validated('key'), $request->validated('method'));

        return (new PaymentSessionResource($session))->response()->header('Cache-Control', 'no-store');
    }

    public function webhook(Request $request, Payments $payments): JsonResponse
    {
        abort_unless($request->isJson(), 422);
        abort_unless(count($request->headers->all('X-Payment-Signature')) === 1, 401);
        $payments->webhook($request->getContent(), (string) $request->header('X-Payment-Signature', ''));

        return $this->accepted();
    }

    public function complete(Request $request, Payments $payments, string $session_id): JsonResponse
    {
        abort_unless(in_array(trim($request->getContent()), ['', '{}'], true), 422);
        $payments->simulate($request->user(), $session_id);

        return $this->accepted();
    }

    private function accepted(): JsonResponse
    {
        return response()->json(['data' => ['accepted' => true]], 202, ['Cache-Control' => 'no-store']);
    }
}
