<?php

namespace App\Services\Restaurants;

use App\Enums\UserRole;
use App\Models\MenuCategory;
use App\Models\MenuItem;
use App\Models\Restaurant;
use App\Models\RestaurantStaff;
use App\Models\User;
use Carbon\CarbonImmutable;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Gate;
use Illuminate\Validation\ValidationException;

final class StaffMenu
{
    public function __construct(private readonly MenuPricing $pricing) {}

    private function membership(User $user, bool $privileged): RestaurantStaff
    {
        $member = RestaurantStaff::query()->join('users', 'users.id', '=', 'restaurant_staff.user_id')
            ->where('users.id', $user->id)->where('users.role', UserRole::Staff->value)
            ->where('users.restaurant_id', $user->restaurant_id)
            ->whereColumn('users.restaurant_id', 'restaurant_staff.restaurant_id')
            ->sharedLock()->first(['restaurant_staff.*']);
        abort_unless($member, 403);
        Gate::forUser($user)->authorize('manageMenu', [MenuItem::class, $privileged, $member]);

        return $member;
    }

    public function read(User $user): array
    {
        return DB::transaction(function () use ($user) {
            $member = $this->membership($user, false);
            // A shared venue lock keeps item versions, translations and offers from
            // different eager-load queries consistent with each other.
            $venue = Restaurant::query()->sharedLock()->findOrFail($member->restaurant_id);
            $at = CarbonImmutable::now();
            $categories = $venue->menuCategories()->orderBy('sort')->orderBy('id')->with([
                'translations',
                'items' => fn (HasMany $items) => $items->orderBy('sort')->orderBy('id'),
                'items.translations',
                'items.discounts' => fn (HasMany $sales) => $this->pricing->activeDiscounts($sales->getQuery(), $at)
                    ->where('restaurant_id', $venue->id),
            ])->get();
            foreach ($categories as $category) {
                foreach ($category->items as $item) {
                    $this->priced($item, $category, $venue, $at);
                }
            }

            return ['restaurant_id' => $venue->id, 'role' => $member->role->value, 'categories' => $categories];
        }, 3);
    }

    public function create(User $user, array $input): MenuItem
    {
        return DB::transaction(function () use ($user, $input) {
            $member = $this->membership($user, true);
            $venue = Restaurant::query()->lockForUpdate()->findOrFail($member->restaurant_id);
            $category = $this->category($input['category_id'], $venue);
            $item = $category->items()->create([
                'price_minor' => $input['price_minor'], 'is_available' => $input['is_available'],
            ]);
            $this->translate($item, $input);
            $item->refresh();
            $at = CarbonImmutable::now();
            $this->audit($user, $item, 'create', null, $at);

            return $this->priced($item, $category, $venue, $at);
        }, 3);
    }

    public function change(User $user, string $id, array $input, ?string $match): MenuItem
    {
        return $this->edit($user, $id, $input, $match, false);
    }

    public function archive(User $user, string $id, ?string $match): void
    {
        $this->edit($user, $id, [], $match, true);
    }

    private function edit(User $user, string $id, array $input, ?string $match, bool $archive): MenuItem
    {
        return DB::transaction(function () use ($user, $id, $input, $match, $archive) {
            $member = $this->membership($user, $archive || array_keys($input) !== ['is_available']);
            abort_unless(ctype_digit($id) && filter_var(ltrim($id, '0'), FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]) !== false, 404);
            // The same lock order as checkout: venue, item, category. Serialize
            // writes before the PostgreSQL budget trigger reads sibling prices.
            $venue = Restaurant::query()->lockForUpdate()->findOrFail($member->restaurant_id);
            $item = MenuItem::query()->whereHas('category', fn ($q) => $q->where('restaurant_id', $venue->id))
                ->lockForUpdate()->find((int) $id);
            if (! $item) {
                abort(MenuItem::query()->whereKey((int) $id)->exists() ? 403 : 404);
            }
            $category = $this->category($item->category_id, $venue);
            abort_if($match !== null && $match !== '"'.$item->version.'"', 412);
            if ($item->is_archived) {
                abort_unless($archive, 409);

                return $item;
            }
            $at = CarbonImmutable::now();
            $before = $this->snapshot($item, $venue->id, $at);
            if ($archive) {
                $item->is_archived = true;
                $item->is_available = false;
            } else {
                $item->price_minor = $input['price_minor'] ?? $item->price_minor;
                $item->is_available = $input['is_available'] ?? $item->is_available;
                if (isset($input['name']) || isset($input['description'])) {
                    $this->translate($item, $input);
                }
                if (array_key_exists('discount_percent', $input)) {
                    $this->replaceDiscount($item, $venue->id, $input['discount_percent'], $at);
                }
            }
            $item->version++;
            $item->saveOrFail();
            $this->audit($user, $item, $archive ? 'archive' : 'update', $before, $at);

            return $this->priced($item, $category, $venue, $at);
        }, 3);
    }

    private function category(int $id, Restaurant $venue): MenuCategory
    {
        $category = MenuCategory::query()->sharedLock()->findOrFail($id);
        abort_unless($category->restaurant_id === $venue->id, 403);

        return $category;
    }

    private function translate(MenuItem $item, array $input): void
    {
        $old = $item->translations()->get()->keyBy('locale');
        $names = $input['name'] ?? $old->pluck('name', 'locale')->all();
        $descriptions = $input['description'] ?? [];
        if (! isset($names['az']) || array_diff_key($descriptions, $names)) {
            throw ValidationException::withMessages(['description' => [__('api.validation_failed')]]);
        }
        $item->translations()->whereNotIn('locale', array_keys($names))->delete();
        foreach ($names as $locale => $name) {
            $description = isset($input['description']) ? ($descriptions[$locale] ?? '') : ($old->get($locale)?->description ?? '');
            DB::table('menu_item_translations')->updateOrInsert(
                ['item_id' => $item->id, 'locale' => $locale], ['name' => trim($name), 'description' => $description],
            );
        }
    }

    private function replaceDiscount(MenuItem $item, int $venue, ?int $percent, CarbonImmutable $at): void
    {
        // Only currently effective rows owned by this venue. Never change a
        // scheduled, expired or foreign offer. The audit retains prior windows.
        $this->pricing->activeDiscounts($item->discounts()->getQuery(), $at)
            ->where('restaurant_id', $venue)->delete();
        if ($percent !== null) {
            $item->discounts()->create([
                'restaurant_id' => $venue, 'percent' => $percent,
                'starts_at' => $at, 'ends_at' => '9999-12-31 23:59:59',
            ]);
        }
    }

    private function snapshot(MenuItem $item, int $venue, CarbonImmutable $at): array
    {
        $item->load(['translations' => fn (HasMany $q) => $q->orderBy('locale'),
            'discounts' => fn (HasMany $q) => $this->pricing->activeDiscounts($q->getQuery(), $at)
                ->where('restaurant_id', $venue)->orderBy('id'),
        ]);

        return [
            'version' => $item->version, 'category_id' => $item->category_id,
            'price_minor' => $item->price_minor, 'is_available' => $item->is_available,
            'is_archived' => $item->is_archived,
            'translations' => $item->translations->map->only(['locale', 'name', 'description'])->all(),
            'discounts' => $item->discounts->map->only(['id', 'percent', 'starts_at', 'ends_at'])->all(),
        ];
    }

    private function audit(User $user, MenuItem $item, string $action, ?array $before, CarbonImmutable $at): void
    {
        DB::table('menu_item_audits')->insert([
            'user_id' => $user->id, 'restaurant_id' => $user->restaurant_id,
            'menu_item_id' => $item->id, 'version' => $item->version, 'action' => $action,
            'before' => $before === null ? null : json_encode($before, JSON_THROW_ON_ERROR),
            'after' => json_encode($this->snapshot($item, $user->restaurant_id, $at), JSON_THROW_ON_ERROR),
            'created_at' => $at->format('Y-m-d H:i:s.u'),
        ]);
    }

    private function priced(MenuItem $item, MenuCategory $category, Restaurant $venue, CarbonImmutable $at): MenuItem
    {
        foreach ($this->pricing->forItem($item, $category, $venue, $at) as $key => $value) {
            $item->setAttribute($key, $value);
        }

        return $item;
    }
}
