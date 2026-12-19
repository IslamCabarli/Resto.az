<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Tests\Support\RestaurantFixtures;
use Tests\TestCase;

class RestaurantBudgetTest extends TestCase
{
    use RefreshDatabase;
    use RestaurantFixtures;

    protected function beforeRefreshingDatabase(): void
    {
        $this->assertTrue(app()->environment('testing'));
        $this->assertSame('sqlite', config('database.default'));
        $this->assertSame(':memory:', config('database.connections.sqlite.database'));
        $this->assertContains(config('database.connections.sqlite.url'), [null, '']);
        $this->assertSame('array', config('cache.default'));
    }

    public function test_budget_pools_items_and_truncates_each_kind_before_adding_without_discounts(): void
    {
        $r = $this->restaurantFixture();
        $main = $this->categoryFixture($r);
        $first = $this->itemFixture($main, ['price_minor' => 10]);
        $this->discountFixture($r, $first, 90);
        $this->itemFixture($main, ['price_minor' => 11]);
        $this->itemFixture($this->categoryFixture($r), ['price_minor' => 20]);
        $this->itemFixture($main, ['price_minor' => 5000, 'is_available' => false]);
        $this->assertSame(13, $r->refresh()->avg_price_per_person_minor);
        foreach (['drink', 'starter', 'dessert', 'other'] as $kind) {
            $category = $this->categoryFixture($r, ['kind' => $kind]);
            $this->itemFixture($category, ['price_minor' => 10]);
            $this->itemFixture($category, ['price_minor' => 11]);
        }
        $this->assertSame(33, $r->refresh()->avg_price_per_person_minor);
    }

    public function test_moves_kind_availability_deletes_and_raw_updates_refresh_both_parents_atomically(): void
    {
        $a = $this->restaurantFixture(['avg_price_per_person_minor' => 0]);
        $b = $this->restaurantFixture(['avg_price_per_person_minor' => 0]);
        $first = $this->categoryFixture($a);
        $second = $this->categoryFixture($b);
        $item = $this->itemFixture($first);
        $this->assertSame(1001, $a->refresh()->avg_price_per_person_minor);
        $item->update(['is_available' => false]);
        $this->assertSame(0, $a->refresh()->avg_price_per_person_minor);
        $item->update(['is_available' => true, 'price_minor' => 99, 'category_id' => $second->id]);
        $this->assertSame(0, $a->refresh()->avg_price_per_person_minor);
        $this->assertSame(99, $b->refresh()->avg_price_per_person_minor);
        $second->update(['kind' => 'dessert']);
        $this->assertSame(0, $b->refresh()->avg_price_per_person_minor);
        $second->update(['kind' => 'drink']);
        $second->update(['restaurant_id' => $a->id]);
        $this->assertSame(99, $a->refresh()->avg_price_per_person_minor);
        $this->assertSame(0, $b->refresh()->avg_price_per_person_minor);
        DB::beginTransaction();
        try {
            DB::table('menu_items')->where('id', $item->id)->update(['price_minor' => 100]);
            $this->assertSame(100, $a->refresh()->avg_price_per_person_minor);
        } finally {
            DB::rollBack();
        }
        $this->assertSame(99, $a->refresh()->avg_price_per_person_minor);
        $item->delete();
        $this->assertSame(0, $a->refresh()->avg_price_per_person_minor);
        $this->itemFixture($second);
        $second->delete();
        $this->assertSame(0, $a->refresh()->avg_price_per_person_minor);
    }

    public function test_command_repairs_only_derived_values_across_chunks_including_empty_and_large_menus(): void
    {
        $r = $this->restaurantFixture();
        foreach (['starter', 'main', 'drink'] as $kind) {
            $this->itemFixture($this->categoryFixture($r, ['kind' => $kind]), ['price_minor' => 2147483647]);
        }
        $this->assertSame(6442450941, $r->refresh()->avg_price_per_person_minor);
        $rows = [];
        for ($i = 1; $i <= 200; $i++) {
            $rows[] = ['slug' => 'budget-test-'.$i, 'status' => 'draft', 'lat' => 40, 'lng' => 49, 'phone' => '+994500000001', 'avg_price_per_person_minor' => 0];
        }
        DB::table('restaurants')->insert($rows);
        $empty = $this->restaurantFixture(['status' => 'suspended']);
        DB::table('restaurants')->where('id', $r->id)->update(['avg_price_per_person_minor' => 0]);
        $this->artisan('restaurants:recalc-prices')->expectsOutput('Checked 202 restaurants; updated 2 budgets.')->assertSuccessful();
        $this->assertSame(6442450941, $r->refresh()->avg_price_per_person_minor);
        $this->assertSame(0, $empty->refresh()->avg_price_per_person_minor);
        $before = $r->getRawOriginal();
        $this->travel(2)->minutes();
        $this->artisan('restaurants:recalc-prices')->expectsOutput('Checked 202 restaurants; updated 0 budgets.')->assertSuccessful();
        $this->assertTrue($before === $r->refresh()->getRawOriginal());
    }
}
