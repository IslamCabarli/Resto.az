<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

final class PayOrderRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user() !== null;
    }

    public function validationData(): array
    {
        $body = $this->isJson() ? json_decode($this->getContent(), true) : null;

        return [
            'method' => is_array($body) && array_keys($body) === ['method'] ? $body['method'] : null,
            'key' => count($this->headers->all('Idempotency-Key')) === 1 ? $this->header('Idempotency-Key') : null,
        ];
    }

    public function rules(): array
    {
        return [
            'method' => ['bail', 'required', 'string', 'in:apple_pay,google_pay'],
            'key' => ['bail', 'required', 'string', 'uuid'],
        ];
    }
}
