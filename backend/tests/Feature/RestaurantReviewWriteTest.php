<?php

namespace Tests\Feature;

use App\Enums\OrderStatus;
use App\Models\DiningTable;
use App\Models\Restaurant;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Laravel\Sanctum\Sanctum;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\Support\RestaurantFixtures;
use Tests\TestCase;

final class RestaurantReviewWriteTest extends TestCase
{
    use RefreshDatabase;
    use RestaurantFixtures;

    private Restaurant $restaurant;

    private DiningTable $table;

    private User $buyer;

    private string $url;

    protected function beforeRefreshingDatabase(): void
    {
        $this->assertTrue(app()->environment('testing'));
        $this->assertSame('sqlite', config('database.default'));
        $this->assertSame(':memory:', config('database.connections.sqlite.database'));
        $this->assertContains(config('database.connections.sqlite.url'), [null, '']);
        $this->assertSame('array', config('cache.default'));
    }

    protected function setUp(): void
    {
        parent::setUp();
        $this->buyer = User::factory()->create(['name' => 'Test author']);
        $this->restaurant = $this->restaurantFixture(['reviews_count' => 0, 'rating' => 0]);
        $this->table = $this->tableFixture($this->restaurant);
        $this->url = '/api/v1/restaurants/'.$this->restaurant->id.'/reviews';
    }

    private function order(OrderStatus $status = OrderStatus::Served): int
    {
        return DB::table('orders')->insertGetId([
            'user_id' => $this->buyer->id, 'restaurant_id' => $this->restaurant->id,
            'table_id' => $this->table->id, 'table_number' => $this->table->number, 'status' => $status->value,
            'subtotal_minor' => 3500, 'discount_minor' => 100, 'coupon_minor' => 0, 'total_minor' => 3400,
            'created_at' => now(), 'updated_at' => now(),
        ]);
    }

    public function test_authenticated_served_review_is_public_once_with_only_the_permitted_fields(): void
    {
        $data = ['order_id' => $this->order(), 'rating' => 5, 'text' => '  Çox dadlı!  '];
        $this->postJson($this->url, $data)->assertUnauthorized();
        $this->postJson('/api/v1/restaurants/no/reviews', [])->assertUnauthorized();
        Sanctum::actingAs($this->buyer);
        $this->freezeSecond();
        $result = $this->postJson($this->url, $data)->assertCreated();
        $this->assertStringContainsString('no-store', $result->headers->get('Cache-Control'));
        $result->assertExactJson(['data' => ['id' => 1, 'rating' => 5, 'user_name' => 'Test author', 'text' => 'Çox dadlı!', 'created_at' => now()->toIso8601String()]]);
        $this->assertDatabaseHas('reviews', ['user_id' => $this->buyer->id, 'restaurant_id' => $this->restaurant->id, 'order_id' => $data['order_id']]);
        $this->postJson($this->url, ['rating' => 1] + $data)->assertUnprocessable()->assertJsonValidationErrors('order_id');
        $this->assertDatabaseCount('reviews', 1);
        $this->assertSame('5.00', $this->restaurant->refresh()->rating);
        $this->assertSame(1, $this->restaurant->reviews_count);
        $this->assertSame($result->json('data'), $this->getJson($this->url)->assertOk()->json('data.0'));
    }

    public function test_same_buyer_can_review_different_served_orders_and_totals_use_exact_source_rows(): void
    {
        $other = $this->restaurantFixture();
        $this->buyer->update(['name' => null]);
        Sanctum::actingAs($this->buyer);
        $ids = [];
        foreach ([1, 5, 5] as $rating) {
            $response = $this->postJson($this->url, ['rating' => $rating, 'order_id' => $this->order()])->assertCreated()
                ->assertJsonPath('data.text', null)->assertJsonPath('data.user_name', '');
            $ids[] = $response->json('data.id');
        }
        $this->assertSame(array_reverse($ids), array_column($this->getJson($this->url)->assertOk()->json('data'), 'id'));
        $this->getJson('/api/v1/restaurants/'.$this->restaurant->id)->assertOk()->assertJsonPath('data.reviews_count', 3)->assertJsonPath('data.rating', 3.67);
        $this->assertSame('4.25', $other->refresh()->rating);
        $this->assertSame(12, $other->reviews_count);
    }

    public function test_nonexistent_foreign_inactive_and_cross_restaurant_orders_do_not_reveal_eligibility(): void
    {
        $other = $this->restaurantFixture();
        $data = ['order_id' => $this->order(), 'rating' => 4];
        Sanctum::actingAs(User::factory()->create());
        $error = $this->postJson($this->url, $data)->assertUnprocessable()->json();
        Sanctum::actingAs($this->buyer);
        $this->postJson($this->url, ['order_id' => PHP_INT_MAX] + $data)->assertUnprocessable()->assertExactJson($error);
        foreach ([$other->id, 0, '-1', '1e2', 'abc', '9223372036854775808'] as $id) {
            $this->postJson('/api/v1/restaurants/'.$id.'/reviews', $data)->assertUnprocessable()->assertExactJson($error);
        }
        $this->restaurant->update(['status' => 'suspended']);
        $this->postJson($this->url, $data)->assertUnprocessable()->assertExactJson($error);
        $this->assertDatabaseCount('reviews', 0);
    }

    public function test_only_served_orders_are_eligible_not_even_paid_or_ready(): void
    {
        Sanctum::actingAs($this->buyer);
        foreach (OrderStatus::cases() as $status) {
            if ($status === OrderStatus::Served) {
                continue;
            }
            $this->postJson($this->url, ['order_id' => $this->order($status), 'rating' => 5])->assertUnprocessable()->assertJsonValidationErrors('order_id');
        }
        $this->assertDatabaseCount('reviews', 0);
        $this->assertSame(0, $this->restaurant->refresh()->reviews_count);
    }

    public static function invalidPayloads(): array
    {
        return array_map(fn ($row) => [$row], [
            ['order_id' => null], ['order_id' => '1'], ['order_id' => -1], ['order_id' => 0], ['order_id' => true], ['order_id' => []],
            ['rating' => null], ['rating' => '5'], ['rating' => false], ['rating' => 1.5], ['rating' => 0], ['rating' => 6], ['rating' => []],
            ['text' => false], ['text' => []], ['text' => "a\0b"], ['user_id' => 1], ['restaurant_id' => 1], ['created_at' => '2026-01-01'], ['status' => 'served'],
        ]);
    }

    #[DataProvider('invalidPayloads')]
    public function test_strict_review_input(array $invalid): void
    {
        Sanctum::actingAs($this->buyer);
        $this->postJson($this->url, $invalid + ['order_id' => $this->order(), 'rating' => 3], ['Accept-Language' => 'ru'])
            ->assertUnprocessable()->assertJsonPath('code', 'validation_failed')->assertHeader('Content-Language', 'ru');
        $this->assertDatabaseCount('reviews', 0);
    }

    public function test_only_json_body_not_form_or_query_can_supply_fields(): void
    {
        Sanctum::actingAs($this->buyer);
        $data = ['order_id' => $this->order(), 'rating' => 4];
        $this->post($this->url, $data, ['Accept' => 'application/json'])->assertUnprocessable();
        $this->postJson($this->url.'?'.http_build_query($data), [])->assertUnprocessable();
        $this->assertDatabaseCount('reviews', 0);
    }

    public function test_failed_aggregate_write_rolls_back_review_and_allows_retry(): void
    {
        Sanctum::actingAs($this->buyer);
        $body = ['rating' => 4, 'order_id' => $this->order(), 'text' => null];
        DB::statement("CREATE TRIGGER prevent_review_update BEFORE UPDATE OF reviews_count ON restaurants BEGIN SELECT RAISE(ABORT, 'fixture'); END");
        $this->postJson($this->url, $body)->assertStatus(500);
        $this->assertDatabaseCount('reviews', 0);
        $this->assertSame(0, $this->restaurant->refresh()->reviews_count);
        DB::statement('DROP TRIGGER prevent_review_update');
        $this->postJson($this->url, $body)->assertCreated();
    }
}
