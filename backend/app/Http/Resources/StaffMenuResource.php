<?php

namespace App\Http\Resources;

use App\Models\MenuCategory;
use App\Support\ApiLocale;
use Illuminate\Http\Request;

final class StaffMenuResource extends ApiResource
{
    public function toArray(Request $request): array
    {
        $locale = ApiLocale::resolve($request);

        return [
            'restaurant_id' => $this->resource['restaurant_id'],
            'role' => $this->resource['role'],
            'categories' => $this->resource['categories']->map(static fn (MenuCategory $category) => [
                'id' => $category->id,
                'name' => $category->translations->firstWhere('locale', $locale)?->name
                    ?? $category->translations->firstWhere('locale', ApiLocale::DEFAULT)?->name ?? '',
                'items' => StaffMenuItemResource::collection($category->items),
            ]),
        ];
    }
}
