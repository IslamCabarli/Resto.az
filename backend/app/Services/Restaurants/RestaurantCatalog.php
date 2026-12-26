<?php

namespace App\Services\Restaurants;

use App\Models\DiningTable;
use App\Models\Restaurant;
use Carbon\CarbonImmutable;
use Carbon\CarbonInterface;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Support\Facades\DB;

final class RestaurantCatalog
{
    public function __construct(private readonly MenuPricing $pricing) {}

    public function find(string $restaurantId): Restaurant
    {
        return $this->restaurantAt($this->validId($restaurantId), CarbonImmutable::now());
    }

    public function reviews(string $restaurantId, int $page, int $perPage): LengthAwarePaginator
    {
        $id = $this->validId($restaurantId);
        abort_unless(Restaurant::query()->active()->whereKey($id)->exists(), 404);

        return DB::table('reviews')->join('users', 'users.id', '=', 'reviews.user_id')
            ->where('reviews.restaurant_id', $id)
            ->orderByDesc('reviews.created_at')->orderByDesc('reviews.id')
            ->paginate($perPage, [
                'reviews.id', 'users.name as user_name', 'reviews.rating', 'reviews.text', 'reviews.created_at',
            ], page: $page);
    }

    public function menu(string $restaurantId): Collection
    {
        $id = $this->validId($restaurantId);
        $at = CarbonImmutable::now();
        // Menu resources use the active venue's ID, not its profile, cuisines or sale badge.
        $restaurant = Restaurant::query()->active()->select('id')->findOrFail($id);
        $restaurant->load([
            'menuCategories' => fn (HasMany $query) => $query->orderBy('sort')->orderBy('id'),
            'menuCategories.translations',
            'menuCategories.items' => fn (HasMany $query) => $query->where('is_archived', false)->orderBy('sort')->orderBy('id'),
            'menuCategories.items.translations',
            'menuCategories.items.discounts' => fn (HasMany $query) => $this->pricing
                ->activeDiscounts($query->getQuery(), $at)->where('restaurant_id', $restaurant->id),
        ]);

        foreach ($restaurant->menuCategories as $category) {
            foreach ($category->items as $item) {
                foreach ($this->pricing->forItem($item, $category, $restaurant, $at) as $field => $value) {
                    $item->setAttribute($field, $value);
                }
            }
        }

        return $restaurant->menuCategories;
    }

    public function resolveTable(#[\SensitiveParameter] string $token): DiningTable
    {
        $at = CarbonImmutable::now();
        $table = DiningTable::query()->where('qr_token', $token)
            ->whereHas('restaurant', fn (Builder $query) => $query->active())->firstOrFail();
        $table->setRelation('restaurant', $this->restaurantAt((string) $table->restaurant_id, $at));

        return $table;
    }

    private function restaurantAt(string $id, CarbonInterface $at): Restaurant
    {
        return $this->publicQuery($at)->findOrFail($id);
    }

    public function publicQuery(CarbonInterface $at, ?bool $discount = null): Builder
    {
        $valid = fn (Builder $query) => $this->pricing->activeDiscounts($query, $at)
            ->whereHas('menuItem', fn (Builder $item) => $item->where('is_archived', false))
            ->whereHas('menuItem.category', fn (Builder $category) => $category
                ->whereColumn('menu_categories.restaurant_id', 'discounts.restaurant_id'));

        $query = Restaurant::query()->active()->with(['translations', 'cuisines'])
            ->withExists(['discounts as has_discounts' => $valid]);

        return match ($discount) {
            true => $query->whereHas('discounts', $valid),
            false => $query->whereDoesntHave('discounts', $valid),
            null => $query,
        };
    }

    private function validId(string $id): string
    {
        abort_unless(ctype_digit($id), 404);
        $id = ltrim($id, '0');
        $maximum = '9223372036854775807';

        // Compare decimal strings before any cast/SQL binding (PostgreSQL bigint).
        abort_if($id === '' || strlen($id) > strlen($maximum)
            || (strlen($id) === strlen($maximum) && strcmp($id, $maximum) > 0), 404);

        return $id;
    }
}
