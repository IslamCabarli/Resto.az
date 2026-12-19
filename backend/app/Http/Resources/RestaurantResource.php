<?php

namespace App\Http\Resources;

use App\Http\Resources\Concerns\ResolvesCatalogTranslations;
use Illuminate\Http\Request;

class RestaurantResource extends ApiResource
{
    use ResolvesCatalogTranslations;

    public function toArray(Request $request): array
    {
        return [
            'id' => (int) $this->id,
            'slug' => $this->slug,
            'name' => $this->translated('name', $request),
            'description' => $this->translated('description', $request),
            'address' => $this->translated('address', $request),
            'phone' => $this->phone,
            'lat' => (float) $this->lat,
            'lng' => (float) $this->lng,
            'cuisines' => $this->resource->getRelation('cuisines')->sortBy('code')->pluck('code')->values()->all(),
            'avg_price_per_person_minor' => (int) $this->avg_price_per_person_minor,
            'rating' => (float) $this->rating,
            'reviews_count' => (int) $this->reviews_count,
            'has_discounts' => (bool) $this->has_discounts,
            'cover_image_url' => $this->cover_image_url,
            'distance_m' => isset($this->distance_m) ? (int) round((float) $this->distance_m) : null,
        ];
    }
}
