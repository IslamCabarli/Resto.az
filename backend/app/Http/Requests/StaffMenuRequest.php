<?php

namespace App\Http\Requests;

use App\Models\MenuItem;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Validator;

final class StaffMenuRequest extends FormRequest
{
    public function authorize(): bool
    {
        $privileged = $this->isMethod('POST') || $this->isMethod('DELETE')
            || ($this->isMethod('PATCH') && array_diff(array_keys($this->validationData()), ['is_available']) !== []);

        return $this->user()->can('manageMenu', [MenuItem::class, $privileged]);
    }

    public function validationData(): array
    {
        // Do not allow query parameters, form strings or Laravel's empty-string
        // conversion to turn a malformed discount into a request to clear it.
        $body = $this->isJson() ? json_decode($this->getContent()) : null;

        return is_object($body) ? json_decode($this->getContent(), true) : [];
    }

    public function rules(): array
    {
        if (! $this->isMethod('PATCH') && ! $this->isMethod('POST')) {
            return [];
        }
        $positive = ['bail', 'required', 'integer:strict', 'between:1,2147483647'];
        $optional = $this->isMethod('PATCH') ? ['sometimes'] : [];
        $rules = [
            'price_minor' => [...$optional, ...$positive],
            'is_available' => [...$optional, 'required', 'boolean:strict'],
            'name' => [...$optional, 'required', 'array:az,en,ru', 'min:1'],
            'name.az' => ['required_with:name'],
            'name.*' => ['required', 'string', 'max:255', 'regex:/\S/u', 'not_regex:/\x00/'],
            'description' => ['sometimes', 'array:az,en,ru'],
            'description.*' => ['string'],
        ];
        if ($this->isMethod('POST')) {
            $rules['category_id'] = ['bail', 'required', 'integer:strict', 'min:1'];
        } else {
            $rules['discount_percent'] = ['sometimes', 'bail', 'nullable', 'integer:strict', 'between:1,90'];
        }

        return $rules;
    }

    public function after(): array
    {
        return [function (Validator $validator): void {
            $input = $this->validationData();
            $write = $this->isMethod('PATCH') || $this->isMethod('POST');
            $version = $this->headers->all('if-match');
            $object = json_decode($this->getContent());
            $fields = ['price_minor', 'is_available', 'name', 'description',
                $this->isMethod('POST') ? 'category_id' : 'discount_percent'];
            if ($this->query->count() || array_diff(array_keys($input), $fields)
                || ($write ? ! $input : ! in_array($this->getContent(), ['', '[]', '{}'], true))
                || (isset($input['discount_percent']) && ! is_int($input['discount_percent']))
                || (array_key_exists('description', $input) && (! is_object($object->description)
                    || array_filter($input['description'], fn ($text) => ! is_string($text) || str_contains($text, "\0"))))
                || ($version && (count($version) !== 1 || ! preg_match('/^"[1-9][0-9]*"$/D', $version[0])))) {
                $validator->errors()->add('menu', __('api.validation_failed'));
            }
        }];
    }
}
