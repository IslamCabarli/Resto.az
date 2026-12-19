<?php

namespace App\Http\Controllers;

use App\Enums\OrderStatus;
use App\Http\Requests\StaffOrderRequest;
use App\Http\Resources\OrderResource;
use App\Services\Orders\StaffOrders;
use Illuminate\Http\JsonResponse;

final class StaffOrderController extends Controller
{
    public function index(StaffOrderRequest $request, StaffOrders $orders): JsonResponse
    {
        $list = $orders->list($request->user(), $request->validated('status'));

        return OrderResource::collection($list)->response()->header('Cache-Control', 'no-store');
    }

    public function update(StaffOrderRequest $request, string $orderId, StaffOrders $orders): JsonResponse
    {
        $order = $orders->change($request->user(), $orderId, OrderStatus::from($request->validated('status')));

        return (new OrderResource($order))->response()->header('Cache-Control', 'no-store');
    }
}
