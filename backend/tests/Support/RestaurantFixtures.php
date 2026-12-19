<?php

namespace Tests\Support;

use App\Models\DiningTable;
use App\Models\Discount;
use App\Models\MenuCategory;
use App\Models\MenuItem;
use App\Models\Restaurant;
use Carbon\CarbonImmutable;
use Carbon\CarbonInterface;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

trait RestaurantFixtures
{
    private function restaurantFixture(array $attributes = []): Restaurant
    {
        $restaurant = Restaurant::factory()->create(array_replace([
            'status' => 'active',
            'lat' => 40.4,
            'lng' => 49.8,
            'phone' => '+994500000001',
            'cover_image_url' => null,
            'avg_price_per_person_minor' => 4321,
            'rating' => '4.25',
            'reviews_count' => 12,
        ], $attributes));

        foreach (['az', 'en', 'ru'] as $locale) {
            DB::table('restaurant_translations')->insert([
                'restaurant_id' => $restaurant->id, 'locale' => $locale,
                'name' => 'Restaurant '.$locale, 'description' => 'Restaurant description '.$locale,
                'address' => 'Synthetic address '.$locale,
            ]);
        }

        return $restaurant;
    }

    private function categoryFixture(Restaurant $restaurant, array $attributes = []): MenuCategory
    {
        $category = MenuCategory::factory()->create(array_replace([
            'restaurant_id' => $restaurant->id, 'kind' => 'main', 'sort' => 10,
        ], $attributes));

        foreach (['az', 'en', 'ru'] as $locale) {
            DB::table('menu_category_translations')->insert([
                'category_id' => $category->id, 'locale' => $locale, 'name' => 'Category '.$locale,
            ]);
        }

        return $category;
    }

    private function itemFixture(MenuCategory $category, array $attributes = []): MenuItem
    {
        $item = MenuItem::factory()->create(array_replace([
            'category_id' => $category->id, 'price_minor' => 1001, 'is_available' => true,
            'sort' => 10, 'image_url' => null,
        ], $attributes));

        foreach (['az', 'en', 'ru'] as $locale) {
            DB::table('menu_item_translations')->insert([
                'item_id' => $item->id, 'locale' => $locale,
                'name' => 'Item '.$locale, 'description' => 'Item description '.$locale,
            ]);
        }

        return $item;
    }

    private function discountFixture(Restaurant $restaurant, MenuItem $item, int $percent = 15, ?CarbonInterface $startsAt = null, ?CarbonInterface $endsAt = null): Discount
    {
        return Discount::factory()->create([
            'restaurant_id' => $restaurant->id, 'menu_item_id' => $item->id, 'percent' => $percent,
            'starts_at' => $startsAt ?? CarbonImmutable::now()->subDay(),
            'ends_at' => $endsAt ?? CarbonImmutable::now()->addDay(),
        ]);
    }

    private function tableFixture(Restaurant $restaurant, array $attributes = []): DiningTable
    {
        return DiningTable::factory()->create(array_replace([
            'restaurant_id' => $restaurant->id, 'number' => 7, 'qr_token' => Str::random(24),
        ], $attributes));
    }

    private function assertRestaurantPayload(array $actual, Restaurant $restaurant, string $locale = 'az', bool $hasDiscounts = false, array $cuisines = [], int $budget = 4321): void
    {
        // Check key names first, so a private-field regression cannot print its values.
        $this->assertSame([
            'id', 'slug', 'name', 'description', 'address', 'phone', 'lat', 'lng', 'cuisines',
            'avg_price_per_person_minor', 'rating', 'reviews_count', 'has_discounts',
            'cover_image_url', 'distance_m',
        ], array_keys($actual));
        // Public contact is required by the contract; never print phone values on failure.
        $this->assertTrue(isset($actual['phone']) && $actual['phone'] === $restaurant->phone);
        $actual['phone'] = '[public contact]';
        sort($cuisines);
        $this->assertSame([
            'id' => (int) $restaurant->id,
            'slug' => $restaurant->slug,
            'name' => 'Restaurant '.$locale,
            'description' => 'Restaurant description '.$locale,
            'address' => 'Synthetic address '.$locale,
            'phone' => '[public contact]',
            'lat' => (float) $restaurant->lat,
            'lng' => (float) $restaurant->lng,
            'cuisines' => $cuisines,
            'avg_price_per_person_minor' => $budget,
            'rating' => 4.25,
            'reviews_count' => 12,
            'has_discounts' => $hasDiscounts,
            'cover_image_url' => $restaurant->cover_image_url,
            'distance_m' => null,
        ], $actual);
    }
}
