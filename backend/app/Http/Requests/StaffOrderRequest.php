<?php

namespace App\Http\Requests;

use App\Enums\OrderStatus;
use App\Enums\UserRole;
use App\Models\RestaurantStaff;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Validator;

final class StaffOrderRequest extends FormRequest
{
    public function authorize(): bool
    {
        $user = $this->user();

        return $user?->role === UserRole::Staff && $user->restaurant_id !== null
            && RestaurantStaff::query()->where('user_id', $user->id)
                ->where('restaurant_id', $user->restaurant_id)->exists();
    }

    public function validationData(): array
    {
        if (! $this->isMethod('PATCH')) {
            return $this->query->all();
        }

        return $this->isJson() && is_object(json_decode($this->getContent())) ? $this->json()->all() : [];
    }

    public function rules(): array
    {
        // A recognized but prohibited status is a transition conflict (409),
        // not a malformed status string (422).
        return ['status' => ['bail', ...($this->isMethod('PATCH') ? [] : ['sometimes']), 'required', 'string', Rule::enum(OrderStatus::class)]];
    }

    public function after(): array
    {
        return [function (Validator $validator): void {
            if (array_diff(array_keys($this->validationData()), ['status']) !== [] || ($this->isMethod('PATCH') && $this->query->count() > 0)) {
                $validator->errors()->add('fields', __('api.validation_failed'));
            }
        }];
    }
}
