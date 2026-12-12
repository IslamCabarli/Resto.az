<?php

namespace App\Http\Requests\Auth;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Support\Facades\Gate;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Validator;

class UpdateMeRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user() !== null && Gate::allows('update', $this->user());
    }

    public function rules(): array
    {
        return [
            'name' => ['sometimes', 'string', 'max:255'],
            'locale' => ['sometimes', 'string', Rule::in(['az', 'en', 'ru'])],
        ];
    }

    public function withValidator(Validator $validator): void
    {
        $validator->after(function (Validator $validator): void {
            if (array_diff(array_keys($this->all()), ['name', 'locale']) !== []) {
                // Whitelist ALL input, including nulls and unexpected/credential fields.
                // Do not reflect arbitrary input field names or values in the error.
                $validator->errors()->add('fields', __('auth.profile_fields'));
            }
        });
    }
}
