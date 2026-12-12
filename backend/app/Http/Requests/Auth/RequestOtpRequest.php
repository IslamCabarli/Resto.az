<?php

namespace App\Http\Requests\Auth;

use Illuminate\Foundation\Http\FormRequest;

class RequestOtpRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'phone' => ['bail', 'required', 'string', 'regex:/\A\+994[1-9][0-9]{8}\z/'],
        ];
    }
}
