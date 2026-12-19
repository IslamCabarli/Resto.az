<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Validator;

final class SearchRestaurantsRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function validationData(): array
    {
        $data = $this->query->all();
        foreach (['min_budget_minor', 'max_budget_minor', 'radius_m', 'page', 'per_page'] as $key) {
            if (! array_key_exists($key, $data)) {
                continue;
            }

            $raw = $data[$key];
            // Canonicalize only unsigned decimal strings. PHP's integer validator
            // rejects overflow; never cast a large input to a saturated integer.
            $data[$key] = is_string($raw) && ctype_digit($raw)
                ? (ltrim($raw, '0') === '' ? '0' : ltrim($raw, '0'))
                : null;
        }
        if (isset($data['has_discount'])) {
            $data['has_discount'] = match ($data['has_discount']) {
                'true' => true,
                'false' => false,
                default => $data['has_discount'],
            };
        }

        return $data;
    }

    public function rules(): array
    {
        $text = ['bail', 'nullable', 'string', 'max:255', 'regex:/\A[^\x00]*\z/u'];
        $unsigned = ['bail', 'sometimes', 'required', 'integer', 'min:0'];

        return [
            'q' => $text,
            'cuisine' => $text,
            'min_budget_minor' => $unsigned,
            'max_budget_minor' => $unsigned,
            'has_discount' => ['bail', 'sometimes', 'required', 'boolean'],
            'lat' => ['bail', 'required_with:lng,radius_m', 'numeric', 'between:-90,90'],
            'lng' => ['bail', 'required_with:lat,radius_m', 'numeric', 'between:-180,180'],
            'radius_m' => $unsigned,
            'sort' => ['bail', 'sometimes', 'required', 'string', 'in:distance,rating,price_asc,price_desc'],
            'page' => ['bail', 'sometimes', 'required', 'integer', 'min:1'],
            'per_page' => ['bail', 'sometimes', 'required', 'integer', 'between:1,50'],
        ];
    }

    public function after(): array
    {
        return [function (Validator $validator): void {
            if ($validator->errors()->isNotEmpty()) {
                return;
            }
            $data = $validator->getData();
            if ((int) ($data['min_budget_minor'] ?? 0) > (int) ($data['max_budget_minor'] ?? PHP_INT_MAX)) {
                $validator->errors()->add('max_budget_minor', __('validation.min.numeric', [
                    'attribute' => 'max_budget_minor', 'min' => $data['min_budget_minor'],
                ]));
            }
            $maxOffsetPages = intdiv(PHP_INT_MAX, (int) ($data['per_page'] ?? 20));
            if ((int) ($data['page'] ?? 1) - 1 > $maxOffsetPages) {
                $validator->errors()->add('page', __('validation.max.numeric', [
                    'attribute' => 'page', 'max' => $maxOffsetPages + 1,
                ]));
            }
        }];
    }
}
