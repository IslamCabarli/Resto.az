<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;

class ResolvedTableResource extends ApiResource
{
    public function toArray(Request $request): array
    {
        return [
            'restaurant' => new RestaurantResource($this->resource->getRelation('restaurant')),
            'table' => new TableResource($this->resource),
        ];
    }
}
