<?php

namespace App\Services\Orders;

use App\Enums\OrderStatus;
use App\Models\Order;
use App\Models\User;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\DB;
use LogicException;

final class Loyalty
{
    public const REQUIRED_PAYMENTS = 10;

    public const MIN_PAYMENT_MINOR = 3000;

    public const COUPON_AMOUNT_MINOR = 500;

    private const EXPIRY_DAYS = 90;

    public function count(User $user): int
    {
        return (int) DB::table('loyalty_progress')->where('user_id', $user->id)->value('qualifying_payments_count');
    }

    // Call within the payment, refund or cancellation transaction after saving
    // the new order status. Re-read all facts under lock; never trust event totals.
    public function synchronize(int $orderId): void
    {
        DB::transaction(function () use ($orderId): void {
            $order = Order::query()->lockForUpdate()->findOrFail($orderId);
            $credit = DB::table('loyalty_order_credits')->where('order_id', $orderId)->first();
            if ($order->status === OrderStatus::Paid) {
                if ($credit || $order->subtotal_minor - $order->discount_minor < self::MIN_PAYMENT_MINOR) {
                    return;
                }
                $this->earn($order);
            } elseif ($credit && $credit->reversed_at === null && in_array($order->status, [OrderStatus::Refunded, OrderStatus::Cancelled], true)) {
                if ((int) $credit->user_id !== (int) $order->user_id) {
                    throw new LogicException('Loyalty owner mismatch.');
                }
                $count = $this->lockedCount($order->user_id);
                DB::table('loyalty_order_credits')->where('order_id', $orderId)->update(['reversed_at' => now()]);
                $this->setCount($order->user_id, max(0, $count - 1));
            }
        }, attempts: 3);
    }

    private function earn(Order $order): void
    {
        // ON CONFLICT also serializes creation of the very first counter row.
        DB::table('loyalty_progress')->insertOrIgnore(['user_id' => $order->user_id]);
        $next = $this->lockedCount($order->user_id) + 1;
        $at = CarbonImmutable::now();
        DB::table('loyalty_order_credits')->insert([
            'order_id' => $order->id, 'user_id' => $order->user_id, 'credited_at' => $at->format('Y-m-d H:i:s.u'),
        ]);
        if ($next === self::REQUIRED_PAYMENTS) {
            DB::table('coupons')->insert([
                'user_id' => $order->user_id, 'earned_order_id' => $order->id,
                'amount_minor' => self::COUPON_AMOUNT_MINOR,
                'expires_at' => $at->addDays(self::EXPIRY_DAYS)->format('Y-m-d H:i:s.u'),
            ]);
            $next = 0;
        }
        $this->setCount($order->user_id, $next);
    }

    private function lockedCount(int $owner): int
    {
        $row = DB::table('loyalty_progress')->where('user_id', $owner)->lockForUpdate()->first();
        if (! $row) {
            throw new LogicException('Missing loyalty progress.');
        }

        return (int) $row->qualifying_payments_count;
    }

    private function setCount(int $owner, int $count): void
    {
        DB::table('loyalty_progress')->where('user_id', $owner)->update(['qualifying_payments_count' => $count]);
    }
}
