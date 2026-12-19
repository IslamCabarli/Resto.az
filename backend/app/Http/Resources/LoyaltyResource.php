<?php

namespace App\Http\Resources;

use App\Services\Orders\Loyalty;
use Illuminate\Http\Request;

final class LoyaltyResource extends ApiResource
{
    public function toArray(Request $request): array
    {
        return [
            'qualifying_payments_count' => (int) $this->resource,
            'required_payments' => Loyalty::REQUIRED_PAYMENTS,
            'min_payment_minor' => Loyalty::MIN_PAYMENT_MINOR,
            'coupon_amount_minor' => Loyalty::COUPON_AMOUNT_MINOR,
        ];
    }
}
