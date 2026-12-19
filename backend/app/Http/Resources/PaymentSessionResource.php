<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;

final class PaymentSessionResource extends ApiResource
{
    public function toArray(Request $request): array
    {
        return [
            'payment_id' => (int) $this->id,
            'method' => $this->method,
            'amount_minor' => (int) $this->amount_minor,
            'client_payload' => ['provider' => $this->provider, 'session_id' => $this->provider_ref],
        ];
    }
}
