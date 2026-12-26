<?php

namespace App\Http\Controllers;

use App\Http\Requests\OrderHistoryRequest;
use App\Http\Requests\StoreOrderRequest;
use App\Http\Resources\OrderResource;
use App\Models\Order;
use App\Services\Orders\CancelOrder;
use App\Services\Orders\CreateOrder;
use App\Support\ApiLocale;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Gate;

final class OrderController extends Controller
{
    public function store(StoreOrderRequest $request, CreateOrder $create): JsonResponse
    {
        $order = $create->execute($request->user(), $request->validated(), ApiLocale::resolve($request), $request->retryKey());

        return (new OrderResource($order))->response()->setStatusCode(201)->header('Cache-Control', 'no-store');
    }

    public function index(OrderHistoryRequest $request): JsonResponse
    {
        $orders = Order::query()->where('user_id', $request->user()->id)->with('items')
            ->orderByDesc('created_at')->orderByDesc('id')
            ->paginate(OrderHistoryRequest::PER_PAGE, page: (int) $request->validated('page', 1));

        return OrderResource::collection($orders)->response()->header('Cache-Control', 'no-store');
    }

    public function cancel(Request $request, string $orderId, CancelOrder $cancel): JsonResponse
    {
        $order = $cancel->execute($request->user(), $orderId);

        return (new OrderResource($order))->response()->header('Cache-Control', 'no-store');
    }

    public function show(Request $request, string $orderId): JsonResponse
    {
        $number = ltrim($orderId, '0');
        abort_unless(ctype_digit($orderId) && filter_var($number, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]) !== false, 404);
        $order = Order::query()->where('user_id', $request->user()->id)->with('items')->findOrFail($number);
        Gate::authorize('view', $order);

        return (new OrderResource($order))->response()->header('Cache-Control', 'no-store');
    }
}
