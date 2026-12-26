<?php

namespace App\Services\Restaurants;

use App\Support\ApiLocale;
use Carbon\CarbonImmutable;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Builder;
use LogicException;

final class RestaurantSearch
{
    public function __construct(private readonly RestaurantCatalog $catalog) {}

    public function paginate(array $filters, string $locale): LengthAwarePaginator
    {
        $discount = isset($filters['has_discount']) ? (bool) $filters['has_discount'] : null;
        $query = $this->catalog->publicQuery(CarbonImmutable::now(), $discount);
        $postgres = $query->getConnection()->getDriverName() === 'pgsql';
        if (! $postgres && (! app()->environment('testing') || $query->getConnection()->getDriverName() !== 'sqlite'
            || $query->getConnection()->getDatabaseName() !== ':memory:' || isset($filters['lat']))) {
            throw new LogicException('Restaurant search requires PostgreSQL with PostGIS.');
        }

        if (isset($filters['q'])) {
            $this->names($query, $filters['q'], $locale, $postgres);
        }
        if (isset($filters['cuisine'])) {
            $query->whereHas('cuisines', fn (Builder $q) => $q->where('code', $filters['cuisine']));
        }
        foreach (['min_budget_minor' => '>=', 'max_budget_minor' => '<='] as $key => $operator) {
            if (isset($filters[$key])) {
                $query->where('avg_price_per_person_minor', $operator, (int) $filters[$key]);
            }
        }

        if (isset($filters['lat'])) {
            $point = 'ST_SetSRID(ST_MakePoint(?, ?), 4326)::geography';
            $bindings = [(float) $filters['lng'], (float) $filters['lat']];
            $query->selectRaw("ST_Distance(location, {$point}) AS distance_m", $bindings);
            if (isset($filters['radius_m'])) {
                $query->whereRaw("ST_DWithin(location, {$point}, ?)", [...$bindings, (int) $filters['radius_m']]);
            }
        }

        match ($filters['sort'] ?? 'distance') {
            'price_asc' => $query->orderBy('avg_price_per_person_minor'),
            'price_desc' => $query->orderByDesc('avg_price_per_person_minor'),
            'rating' => $query->orderByDesc('rating'),
            'distance' => isset($filters['lat']) ? $query->orderBy('distance_m') : null,
        };

        return $query->orderBy('restaurants.id')->paginate(
            perPage: (int) ($filters['per_page'] ?? 20), page: (int) ($filters['page'] ?? 1),
        );
    }

    private function names(Builder $query, string $text, string $locale, bool $postgres): void
    {
        // Escape LIKE wildcards as literals. An explicit escape keeps backslashes literal too.
        $pattern = '%'.strtr($text, ['!' => '!!', '%' => '!%', '_' => '!_']).'%';
        $operator = $postgres ? 'ILIKE' : 'LIKE';
        $matches = function (Builder $translations, string $key) use ($pattern, $operator, $locale): void {
            $table = $translations->getModel()->getTable();
            $translations->whereRaw("name {$operator} ? ESCAPE '!'", [$pattern])
                ->where(function (Builder $language) use ($locale, $table, $key): void {
                    $language->where('locale', $locale);
                    if ($locale !== ApiLocale::DEFAULT) {
                        // Fall back only if this restaurant/item has no translation in the requested language.
                        $language->orWhere(fn (Builder $az) => $az->where('locale', ApiLocale::DEFAULT)
                            ->whereNotExists(fn ($preferred) => $preferred->selectRaw('1')->from($table.' as preferred')
                                ->whereColumn('preferred.'.$key, $table.'.'.$key)->where('preferred.locale', $locale)));
                    }
                });
        };
        $query->where(fn (Builder $names) => $names
            ->whereHas('translations', fn (Builder $q) => $matches($q, 'restaurant_id'))
            ->orWhereHas('menuCategories.items', fn (Builder $items) => $items->where('is_archived', false)
                ->whereHas('translations', fn (Builder $q) => $matches($q, 'item_id'))));
    }
}
