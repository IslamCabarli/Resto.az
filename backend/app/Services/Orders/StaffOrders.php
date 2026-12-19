<?php

namespace App\Services\Orders;

use App\Enums\OrderStatus;
use App\Enums\RestaurantStaffRole;
use App\Enums\UserRole;
use App\Jobs\PublishKitchenOrder;
use App\Models\Order;
use App\Models\RestaurantStaff;
use App\Models\User;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Support\Facades\DB;
use Symfony\Component\HttpKernel\Exception\ConflictHttpException;

final class StaffOrders
{
    public function __construct(private readonly OrderTransitions $transitions, private readonly Loyalty $loyalty) {}

    // Recheck and hold both the account assignment and the matching pivot
    // through the transaction. Never derive restaurant or role from input.
    private function membership(User $actor): RestaurantStaff
    {
        $membership = RestaurantStaff::query()
            ->join('users', 'users.id', '=', 'restaurant_staff.user_id')
            ->where('users.id', $actor->getKey())
            ->where('users.role', UserRole::Staff->value)
            ->where('users.restaurant_id', $actor->restaurant_id)
            ->whereColumn('users.restaurant_id', 'restaurant_staff.restaurant_id')
            ->sharedLock()->first(['restaurant_staff.*']);
        abort_unless($membership, 403);

        return $membership;
    }

    public function list(User $actor, ?string $status): Collection
    {
        return DB::transaction(function () use ($actor, $status) {
            $membership = $this->membership($actor);

            return Order::query()->where('restaurant_id', $membership->restaurant_id)
                ->when($status !== null, fn ($query) => $query->where('status', $status))
                ->with('items')->orderByDesc('created_at')->orderByDesc('id')->get();
        });
    }

    public function change(User $actor, string $orderId, OrderStatus $target): Order
    {
        return DB::transaction(function () use ($actor, $orderId, $target) {
            $membership = $this->membership($actor);
            $number = ltrim($orderId, '0');
            abort_unless(ctype_digit($orderId) && filter_var($number, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]) !== false, 404);
            $order = Order::query()->where('restaurant_id', $membership->restaurant_id)->lockForUpdate()->findOrFail($number);

            // Payment/refund edges are not staff actions, even for managers.
            if (in_array($target, [OrderStatus::Created, OrderStatus::Paid, OrderStatus::Refunded], true)) {
                throw new ConflictHttpException;
            }
            $this->transitions->assertAllowed($order->status, $target, kitchen: $membership->role === RestaurantStaffRole::Kitchen);
            $visible = $order->status !== OrderStatus::Created;
            $order->status = $target;
            $order->saveOrFail();
            if ($target === OrderStatus::Cancelled) {
                $this->loyalty->synchronize($order->id);
            }

            $order->load('items');
            if ($visible) {
                $snapshot = clone $order;
                DB::afterCommit(static fn () => PublishKitchenOrder::enqueue($snapshot));
            }

            return $order;
        }, attempts: 3);
    }
}
