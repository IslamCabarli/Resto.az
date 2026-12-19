<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

final class OrderHistoryRequest extends FormRequest
{
    public const PER_PAGE = 20;

    public function authorize(): bool
    {
        return $this->user() !== null;
    }

    public function validationData(): array
    {
        return $this->query->all();
    }

    public function rules(): array
    {
        return ['page' => ['bail', 'sometimes', 'required', 'integer', 'min:1', 'max:'.(intdiv(PHP_INT_MAX, self::PER_PAGE) + 1)]];
    }
}
