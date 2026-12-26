<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Support\Str;
use Illuminate\Validation\Validator;

final class StoreOrderRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user() !== null;
    }

    public function validationData(): array
    {
        // A JSON object with numeric property names is not an order line array.
        $body = $this->isJson() ? json_decode($this->getContent()) : null;
        if (! is_object($body) || ! is_array($body->items ?? null)) {
            return [];
        }

        return $this->json()->all();
    }

    public function rules(): array
    {
        $positive = ['bail', 'required', 'integer:strict', 'min:1'];

        return [
            'table_id' => $positive,
            'coupon_id' => ['bail', 'nullable', 'integer:strict', 'min:1'],
            'items' => ['bail', 'required', 'array', 'list', 'min:1'],
            'items.*' => ['bail', 'required', 'array:menu_item_id,quantity,note'],
            'items.*.menu_item_id' => $positive,
            'items.*.quantity' => $positive,
            'items.*.note' => ['bail', 'nullable', 'string', 'regex:/\A[^\x00]*\z/u'],
        ];
    }

    public function retryKey(): ?string
    {
        return $this->hasHeader('Idempotency-Key') ? strtolower((string) $this->header('Idempotency-Key')) : null;
    }

    public function after(): array
    {
        return [function (Validator $validator): void {
            $key = $this->retryKey();
            if ($key !== null && (count($this->headers->all('Idempotency-Key')) !== 1 || ! Str::isUuid($key))) {
                $validator->errors()->add('Idempotency-Key', __('api.validation_failed'));
            }
            if (array_diff(array_keys($validator->getData()), ['table_id', 'coupon_id', 'items']) !== []) {
                $validator->errors()->add('fields', __('api.validation_failed'));
            }
        }];
    }
}
