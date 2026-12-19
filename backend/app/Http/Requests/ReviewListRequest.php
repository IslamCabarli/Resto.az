<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

final class ReviewListRequest extends FormRequest
{
    public const PER_PAGE = 20;

    public function authorize(): bool
    {
        return true;
    }

    public function validationData(): array
    {
        return $this->query->all();
    }

    public function rules(): array
    {
        $maximum = intdiv(PHP_INT_MAX, self::PER_PAGE) + 1;

        return ['page' => ['bail', 'sometimes', 'required', 'integer', 'min:1', 'max:'.$maximum]];
    }
}
