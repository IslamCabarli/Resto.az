<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Validator;

final class StoreReviewRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user() !== null;
    }

    public function validationData(): array
    {
        if (! $this->isJson() || ! is_object(json_decode($this->getContent()))) {
            return [];
        }

        return $this->json()->all();
    }

    public function rules(): array
    {
        return [
            'order_id' => ['bail', 'required', 'integer:strict', 'min:1'],
            'rating' => ['bail', 'required', 'integer:strict', 'between:1,5'],
            'text' => ['bail', 'nullable', 'string', 'regex:/\A[^\x00]*\z/u'],
        ];
    }

    public function after(): array
    {
        return [function (Validator $validator): void {
            if (array_diff(array_keys($validator->getData()), ['order_id', 'rating', 'text']) !== []) {
                $validator->errors()->add('fields', __('api.validation_failed'));
            }
        }];
    }
}
