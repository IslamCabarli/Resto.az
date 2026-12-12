<?php

namespace App\Services\Restaurants;

use App\Models\MenuCategory;
use App\Models\MenuItem;
use App\Models\Restaurant;
use Carbon\CarbonInterface;
use Illuminate\Database\Eloquent\Builder;

final class MenuPricing
{
    public function activeDiscounts(Builder $query, CarbonInterface $at): Builder
    {
        // DateTime bindings normally drop microseconds. Keep the same precise
        // instant for SQL existence checks and the in-memory price calculation.
        $instant = $at->format($at->microsecond === 0 ? 'Y-m-d H:i:s' : 'Y-m-d H:i:s.u');

        return $query->where('starts_at', '<=', $instant)->where('ends_at', '>=', $instant)
            ->whereBetween('percent', [1, 90]);
    }

    /** @return array{discount_percent: ?int, discounted_price_minor: ?int} */
    public function forItem(MenuItem $item, MenuCategory $category, Restaurant $restaurant, CarbonInterface $at): array
    {
        $percent = null;

        // A corrupt discount FK must not turn another restaurant's item into a sale.
        if ((string) $category->restaurant_id === (string) $restaurant->id
            && (string) $item->category_id === (string) $category->id) {
            foreach ($item->discounts as $discount) {
                $candidate = (int) $discount->percent;
                if ((string) $discount->restaurant_id === (string) $restaurant->id
                    && (string) $discount->menu_item_id === (string) $item->id
                    && $candidate >= 1 && $candidate <= 90
                    && $discount->starts_at <= $at && $discount->ends_at >= $at) {
                    $percent = max($percent ?? 0, $candidate);
                }
            }
        }

        return [
            'discount_percent' => $percent,
            'discounted_price_minor' => $percent === null
                ? null
                : intdiv((int) $item->price_minor * (100 - $percent) + 50, 100),
        ];
    }
}
