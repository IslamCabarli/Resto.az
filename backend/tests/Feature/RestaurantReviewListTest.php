<?php

namespace Tests\Feature;

use App\Models\DiningTable;
use App\Models\Restaurant;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

class RestaurantReviewListTest extends TestCase
{
    use RefreshDatabase;

    protected function beforeRefreshingDatabase(): void
    {
        $this->assertTrue(app()->environment('testing'));
        $this->assertSame('sqlite', config('database.default'));
        $this->assertSame(':memory:', config('database.connections.sqlite.database'));
        $this->assertContains(config('database.connections.sqlite.url'), [null, '']);
        $this->assertSame('array', config('cache.default'));
    }

    public function test_guest_list_is_scoped_paginated_newest_first_and_whitelisted(): void
    {
        $r = Restaurant::factory()->create(['status' => 'active']);
        $other = Restaurant::factory()->create(['status' => 'active']);
        $user = User::factory()->create(['name' => 'Test author']);
        $firstTable = DiningTable::factory()->create(['restaurant_id' => $r->id]);
        $otherTable = DiningTable::factory()->create(['restaurant_id' => $other->id]);
        foreach (range(1, 22) as $number) {
            $table = $number === 22 ? $otherTable : $firstTable;
            DB::table('orders')->insert([
                'id' => 100 + $number, 'user_id' => $user->id, 'restaurant_id' => $table->restaurant_id,
                'table_id' => $table->id, 'table_number' => $table->number, 'status' => 'served',
                'subtotal_minor' => 500, 'discount_minor' => 0, 'coupon_minor' => 0, 'total_minor' => 500,
                'created_at' => '2026-12-17 12:00:00', 'updated_at' => '2026-12-17 12:30:00',
            ]);
            DB::table('reviews')->insert([
                'id' => $number, 'order_id' => 100 + $number, 'user_id' => $user->id,
                'restaurant_id' => $number === 22 ? $other->id : $r->id,
                'rating' => 4, 'text' => $number === 1 ? null : 'Test',
                'created_at' => $number === 1 ? '2026-12-19 15:00:00' : '2026-12-18 15:00:00',
            ]);
        }
        $url = '/api/v1/restaurants/00'.$r->id.'/reviews';
        $first = $this->getJson($url, ['Authorization' => 'Bearer invalid'])->assertOk();
        $this->assertSame(['data', 'meta'], array_keys($first->json()));
        $this->assertSame(['page' => 1, 'per_page' => 20, 'total' => 21], $first->json('meta'));
        $this->assertSame([1, ...range(21, 3)], array_column($first->json('data'), 'id'));
        $this->assertSame(['id', 'user_name', 'rating', 'text', 'created_at'], array_keys($first->json('data.0')));
        $this->assertSame([
            'id' => 1, 'user_name' => 'Test author', 'rating' => 4, 'text' => null,
            'created_at' => '2026-12-19T15:00:00+00:00',
        ], $first->json('data.0'));
        $user->update(['name' => null]);
        $second = $this->getJson($url.'?page=2')->assertOk();
        $this->assertSame(['page' => 2, 'per_page' => 20, 'total' => 21], $second->json('meta'));
        $this->assertSame([2], array_column($second->json('data'), 'id'));
        $this->assertSame('', $second->json('data.0.user_name'));
        $this->getJson($url.'?page=3')->assertOk()->assertJsonPath('data', []);
    }

    public function test_real_empty_page_ignores_body_and_bad_pages_have_object_errors(): void
    {
        $r = Restaurant::factory()->create(['status' => 'active']);
        $url = '/api/v1/restaurants/'.$r->id.'/reviews';
        $this->json('GET', $url, ['page' => 3])->assertOk()->assertExactJson([
            'data' => [], 'meta' => ['page' => 1, 'per_page' => 20, 'total' => 0],
        ]);
        foreach (['0', '-1', '1.2', '2e4', '9223372036854775807', '461168601842738792', ''] as $page) {
            $response = $this->getJson($url.'?page='.$page, ['Accept-Language' => 'ru'])
                ->assertUnprocessable()->assertJsonPath('code', 'validation_failed')->assertHeader('Content-Language', 'ru');
            $this->assertIsObject(json_decode($response->getContent())->errors);
        }
        $this->getJson($url.'?page[]=1')->assertUnprocessable();
    }

    public function test_no_private_restaurant_or_nonexistent_ids_are_exposed(): void
    {
        $draft = Restaurant::factory()->create(['status' => 'draft']);
        $suspended = Restaurant::factory()->create(['status' => 'suspended']);
        foreach ([$draft->id, $suspended->id, '99999', 'bad', '0', '9223372036854775808'] as $id) {
            $this->getJson('/api/v1/restaurants/'.$id.'/reviews')->assertNotFound()->assertJsonPath('code', 'not_found');
        }
    }
}
