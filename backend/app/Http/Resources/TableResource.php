<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;

class TableResource extends ApiResource
{
    public function toArray(Request $request): array
    {
        return ['id' => (int) $this->id, 'number' => (int) $this->number];
    }
}
