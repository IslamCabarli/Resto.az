<?php

namespace App\Http\Requests\Auth;

class VerifyOtpRequest extends RequestOtpRequest
{
    public function rules(): array
    {
        return [
            ...parent::rules(),
            'code' => ['bail', 'required', 'string', 'regex:/\A[0-9]{6}\z/'],
            'device_name' => ['sometimes', 'string', 'max:255'],
        ];
    }
}
