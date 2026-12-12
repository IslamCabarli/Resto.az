<?php

namespace App\Http\Resources;

use App\Http\Resources\Concerns\ResolvesCatalogTranslations;
use Illuminate\Http\Request;

class MenuCategoryResource extends ApiResource
{
    use ResolvesCatalogTranslations;

    public function toArray(Request $request): array
    {
        return [
            'id' => (int) $this->id,
            'name' => $this->translated('name', $request),
            'items' => MenuItemResource::collection($this->resource->getRelation('items')),
        ];
    }
}
