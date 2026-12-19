<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

final class KitchenChannelRequest extends FormRequest
{
    public function validationData(): array
    {
        $data = $this->isJson() ? json_decode($this->getContent(), true) : null;
        if (! is_array($data) || count($data) !== 2 || $this->query->count() > 0) {
            return [];
        }

        return $data;
    }

    public function rules(): array
    {
        return [
            'socket_id' => ['bail', 'required', 'string', 'regex:/\A[0-9]{1,20}\.[0-9]{1,20}\z/'],
            'channel_name' => ['bail', 'required', 'string', 'regex:/\Aprivate-restaurant\.[1-9][0-9]{0,18}\.orders\z/'],
        ];
    }
}
