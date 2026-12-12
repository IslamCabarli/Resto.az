<?php

namespace App\Http\Resources;

use App\Http\Resources\Concerns\ResolvesCatalogTranslations;
use Illuminate\Http\Request;

class MenuItemResource extends ApiResource
{
    use ResolvesCatalogTranslations;

    public function toArray(Request $request): array
    {
        return [
            'id' => (int) $this->id,
            'name' => $this->translated('name', $request),
            'description' => $this->translated('description', $request),
            'price_minor' => (int) $this->price_minor,
            'discount_percent' => $this->discount_percent,
            'discounted_price_minor' => $this->discounted_price_minor,
            'image_url' => $this->image_url,
            'is_available' => (bool) $this->is_available,
        ];
    }
}
