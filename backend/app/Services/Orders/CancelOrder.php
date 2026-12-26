<?php

namespace App\Services\Orders;

use App\Enums\OrderStatus;
use App\Models\Order;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Gate;

final class CancelOrder
{
    public function __construct(private readonly OrderTransitions $transitions, private readonly Loyalty $loyalty) {}

    public function execute(User $actor, string $orderId): Order
    {
        $id = ltrim($orderId, '0');
        abort_unless(ctype_digit($orderId) && filter_var($id, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]) !== false, 404);

        return DB::transaction(function () use ($actor, $id) {
            // Match Payments::open lock order. Never race opening or settling a session.
            $actor->lockProfile();
            $order = Order::query()->where('user_id', $actor->id)->lockForUpdate()->findOrFail($id);
            Gate::forUser($actor)->authorize('view', $order);
            if ($order->status === OrderStatus::Cancelled) {
                return $order->load('items');
            }
            abort_if($order->status !== OrderStatus::Created || DB::table('payments')
                ->where('order_id', $order->id)->where('status', '!=', 'failed')->exists(), 409);
            $this->transitions->assertAllowed($order->status, OrderStatus::Cancelled);
            $order->status = OrderStatus::Cancelled;
            $order->saveOrFail();
            $this->loyalty->synchronize($order->id);

            return $order->load('items');
        }, attempts: 3);
    }
}
