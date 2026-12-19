<?php

namespace App\Services\Payments;

use App\Enums\OrderStatus;
use App\Models\Order;
use Illuminate\Support\Facades\DB;

final class PayoutLedger
{
    // Positive magnitudes; a reversal offsets its original, never overwrites it.
    public function record(Order $order, int $paymentId): void
    {
        if ($order->status === OrderStatus::Refunded) {
            $original = DB::table('payouts')->where('payment_id', $paymentId)->where('status', '!=', 'reversed')
                ->sole(['restaurant_id', 'gross_minor', 'commission_minor', 'restaurant_minor', 'coupon_minor']);
            $amounts = (array) $original;
            $status = 'reversed';
        } else {
            $gross = $order->subtotal_minor - $order->discount_minor;
            // Exact floor(gross * 5 / 100), without overflowing a signed bigint.
            $commission = intdiv($gross, 20);
            $amounts = [
                'restaurant_id' => $order->restaurant_id, 'gross_minor' => $gross,
                'commission_minor' => $commission, 'restaurant_minor' => $gross - $commission,
                'coupon_minor' => $order->coupon_minor,
            ];
            $status = 'pending';
        }
        $now = now();
        DB::table('payouts')->insert($amounts + [
            'payment_id' => $paymentId, 'status' => $status, 'created_at' => $now, 'updated_at' => $now,
        ]);
    }
}
