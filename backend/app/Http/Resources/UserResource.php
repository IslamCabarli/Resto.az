<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;

class UserResource extends ApiResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'phone' => $this->phone,
            'name' => $this->name,
            'locale' => $this->locale,
            'role' => $this->role->value,
            'restaurant_id' => $this->restaurant_id,
        ];
    }
}
