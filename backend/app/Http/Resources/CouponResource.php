<?php

namespace App\Http\Resources;

use Carbon\CarbonImmutable;
use Illuminate\Http\Request;

final class CouponResource extends ApiResource
{
    public function __construct($resource, private readonly CarbonImmutable $at)
    {
        parent::__construct($resource);
    }

    public function toArray(Request $request): array
    {
        $expiry = $this->expires_at === null ? null : CarbonImmutable::parse($this->expires_at);
        $expired = $expiry !== null && $expiry <= $this->at;

        return [
            'id' => (int) $this->id,
            'amount_minor' => (int) $this->amount_minor,
            'status' => $this->status === 'active' && $expired ? 'expired' : $this->status,
            'expires_at' => $expiry?->toIso8601String(),
        ];
    }
}
