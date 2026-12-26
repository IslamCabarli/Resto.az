<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;

final class StaffMenuItemResource extends ApiResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'category_id' => $this->category_id,
            'version' => $this->version,
            'name' => (object) $this->translations->pluck('name', 'locale')->all(),
            'description' => (object) $this->translations->pluck('description', 'locale')->all(),
            'price_minor' => $this->price_minor,
            'is_available' => $this->is_available,
            'is_archived' => $this->is_archived,
            'discount_percent' => $this->discount_percent,
            'discounted_price_minor' => $this->discounted_price_minor,
            'image_url' => $this->image_url,
        ];
    }
}
