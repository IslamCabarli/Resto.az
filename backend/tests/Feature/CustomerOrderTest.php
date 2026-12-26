<?php

namespace Tests\Feature;

use App\Models\DiningTable;
use App\Models\MenuItem;
use App\Models\Restaurant;
use App\Models\User;
use Carbon\CarbonImmutable;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Laravel\Sanctum\Sanctum;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\Support\RestaurantFixtures;
use Tests\TestCase;

class CustomerOrderTest extends TestCase
{
    use RefreshDatabase;
    use RestaurantFixtures;

    private const URL = '/api/v1/orders';

    private User $customer;

    private Restaurant $restaurant;

    private DiningTable $table;

    private MenuItem $item;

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
        $this->travelTo(CarbonImmutable::parse('2026-12-19 11:00:00 UTC'));
        $this->customer = User::factory()->create();
        $this->restaurant = $this->restaurantFixture();
        $this->table = $this->tableFixture($this->restaurant);
        $this->item = $this->itemFixture($this->categoryFixture($this->restaurant), ['price_minor' => 1005]);
    }

    private function body(): array
    {
        return ['table_id' => $this->table->id, 'items' => [['menu_item_id' => $this->item->id, 'quantity' => 2, 'note' => 'Soğansız']]];
    }

    private function coupon(array $values = []): int
    {
        return DB::table('coupons')->insertGetId($values + [
            'user_id' => $this->customer->id, 'amount_minor' => 500, 'expires_at' => now()->addDay(),
        ]);
    }

    public function test_authentication_required_before_body_or_resource_lookup(): void
    {
        $this->postJson(self::URL, [])->assertUnauthorized();
        $this->getJson(self::URL)->assertUnauthorized();
        $this->getJson(self::URL.'/unknown')->assertUnauthorized();
        $this->assertDatabaseCount('orders', 0);
    }

    public function test_price_name_and_table_are_frozen_and_only_the_owner_can_read(): void
    {
        Sanctum::actingAs($this->customer);
        $this->discountFixture($this->restaurant, $this->item, 5);
        $this->discountFixture($this->restaurant, $this->item, 10, now()->subDay(), now());
        $this->discountFixture($this->restaurant, $this->item, 90, now()->subDay(), now()->subSecond());
        $this->discountFixture($this->restaurantFixture(), $this->item, 80);
        $coupon = $this->coupon();
        $response = $this->postJson(self::URL, $this->body() + ['coupon_id' => $coupon], ['Accept-Language' => 'ru'])->assertCreated();
        $id = $response->json('data.id');
        $this->assertIsInt($id);
        $expected = ['data' => [
            'id' => $id, 'restaurant_id' => $this->restaurant->id, 'status' => 'created',
            'table' => ['id' => $this->table->id, 'number' => 7],
            'items' => [['menu_item_id' => $this->item->id, 'name' => 'Item ru', 'quantity' => 2, 'unit_price_minor' => 905, 'note' => 'Soğansız']],
            'subtotal_minor' => 2010, 'discount_minor' => 200, 'coupon_minor' => 500, 'total_minor' => 1310,
            'created_at' => '2026-12-19T11:00:00+00:00',
        ]];
        $response->assertExactJson($expected);
        $this->assertDatabaseHas('coupons', ['id' => $coupon, 'used_order_id' => $id, 'status' => 'used']);
        $this->assertDatabaseHas('orders', ['id' => $id, 'user_id' => $this->customer->id]);
        $this->item->update(['price_minor' => 9999, 'is_available' => false]);
        $this->table->update(['number' => 50]);
        DB::table('menu_item_translations')->where('item_id', $this->item->id)->update(['name' => 'New']);
        $this->restaurant->update(['status' => 'suspended']);
        $detail = $this->getJson(self::URL.'/00'.$id)->assertOk()->assertExactJson($expected);
        $this->assertStringContainsString('no-store', (string) $detail->headers->get('Cache-Control'));
        $this->getJson(self::URL)->assertExactJson(['data' => [$expected['data']], 'meta' => ['page' => 1, 'per_page' => 20, 'total' => 1]]);
        Sanctum::actingAs(User::factory()->create());
        $this->getJson(self::URL.'/'.$id)->assertNotFound();
        $this->getJson(self::URL.'?user_id='.$this->customer->id)->assertJsonPath('data', [])->assertJsonPath('meta.total', 0);
    }

    public function test_unavailable_foreign_or_inactive_items_cannot_consume_a_coupon_or_create_partial_rows(): void
    {
        Sanctum::actingAs($this->customer);
        $foreign = $this->restaurantFixture();
        $foreignItem = $this->itemFixture($this->categoryFixture($foreign));
        $unavailable = $this->itemFixture($this->categoryFixture($this->restaurant), ['is_available' => false]);
        $coupon = $this->coupon();
        foreach ([$foreignItem->id, $unavailable->id, 999999] as $item) {
            $body = $this->body() + ['coupon_id' => $coupon];
            $body['items'][] = ['menu_item_id' => $item, 'quantity' => 1];
            $this->postJson(self::URL, $body)->assertUnprocessable()->assertJsonValidationErrors('items');
        }
        $this->restaurant->update(['status' => 'draft']);
        $this->postJson(self::URL, $this->body())->assertUnprocessable()->assertJsonValidationErrors('table_id');
        $this->assertDatabaseCount('orders', 0);
        $this->assertDatabaseCount('order_items', 0);
        $this->assertDatabaseHas('coupons', ['id' => $coupon, 'status' => 'active', 'used_order_id' => null]);
    }

    public function test_coupon_reads_are_authenticated_private_and_empty_before_earning(): void
    {
        $url = '/api/v1/me/coupons';
        $this->getJson($url)->assertUnauthorized()->assertJsonPath('code', 'unauthenticated');
        $other = User::factory()->create();
        $this->coupon(['user_id' => $other->id]);
        Sanctum::actingAs($this->customer);
        $response = $this->getJson($url.'?user_id='.$other->id)->assertOk()->assertExactJson(['data' => []]);
        $this->assertStringContainsString('no-store', $response->headers->get('Cache-Control'));
    }

    public function test_coupon_listing_shares_expiry_boundary_with_checkout_and_never_mutates_rows(): void
    {
        Sanctum::actingAs($this->customer);
        $expired = $this->coupon(['expires_at' => now()]);
        $used = $this->coupon(['expires_at' => now()->addSecond()]);
        $this->postJson(self::URL, $this->body() + ['coupon_id' => $used])->assertCreated();
        $valid = $this->coupon(['expires_at' => null]);
        $newest = $this->coupon(['expires_at' => now()->addSeconds(2)]);
        $this->coupon(['user_id' => User::factory()->create()->id]);
        $first = $this->getJson('/api/v1/me/coupons')->assertOk()->assertJsonCount(4, 'data')->json('data');
        $this->assertSame([$newest, $valid, $used, $expired], array_column($first, 'id'));
        $this->assertSame(['active', 'active', 'used', 'expired'], array_column($first, 'status'));
        $this->assertSame(['id' => $valid, 'amount_minor' => 500, 'status' => 'active', 'expires_at' => null], $first[1]);
        $this->assertSame(now()->addSeconds(2)->toIso8601String(), $first[0]['expires_at']);
        $this->travel(2)->seconds();
        $this->assertSame(['expired', 'active', 'used', 'expired'], array_column($this->getJson('/api/v1/me/coupons')->assertOk()->json('data'), 'status'));
        $this->assertDatabaseHas('coupons', ['id' => $newest, 'status' => 'active']);
        $this->postJson(self::URL, $this->body() + ['coupon_id' => $newest])->assertUnprocessable();
    }

    public function test_coupon_expiry_ownership_reuse_and_zero_floor(): void
    {
        Sanctum::actingAs($this->customer);
        $this->item->update(['price_minor' => 99]);
        foreach ([$this->coupon(['expires_at' => now()]), $this->coupon(['status' => 'expired']),
            $this->coupon(['user_id' => User::factory()->create()->id]), 99999] as $invalid) {
            $this->postJson(self::URL, $this->body() + ['coupon_id' => $invalid])->assertUnprocessable()->assertJsonValidationErrors('coupon_id');
        }
        $coupon = $this->coupon();
        $body = $this->body() + ['coupon_id' => $coupon];
        $this->postJson(self::URL, $body)->assertCreated()->assertJsonPath('data.total_minor', 0)->assertJsonPath('data.coupon_minor', 198);
        $this->postJson(self::URL, $body)->assertUnprocessable()->assertJsonValidationErrors('coupon_id');
        $this->assertDatabaseCount('orders', 1);
    }

    public function test_database_failure_after_line_inserts_rolls_back_every_write(): void
    {
        Sanctum::actingAs($this->customer);
        $coupon = $this->coupon();
        DB::unprepared("CREATE TRIGGER fail_redemption BEFORE UPDATE ON coupons BEGIN SELECT RAISE(ABORT, 'test rollback'); END");
        $this->postJson(self::URL, $this->body() + ['coupon_id' => $coupon])->assertStatus(500)->assertJsonPath('code', 'server_error');
        $this->assertDatabaseCount('orders', 0);
        $this->assertDatabaseCount('order_items', 0);
        $this->assertDatabaseHas('coupons', ['id' => $coupon, 'status' => 'active']);
    }

    public function test_repeated_items_keep_separate_notes_and_translation_falls_back_to_az(): void
    {
        Sanctum::actingAs($this->customer);
        DB::table('menu_item_translations')->where('locale', 'en')->delete();
        $body = $this->body();
        $body['items'][] = ['menu_item_id' => $this->item->id, 'quantity' => 1];
        $this->postJson(self::URL, $body, ['Accept-Language' => 'en'])->assertCreated()
            ->assertJsonCount(2, 'data.items')->assertJsonPath('data.items.0.note', 'Soğansız')
            ->assertJsonPath('data.items.1.note', null)->assertJsonPath('data.items.1.name', 'Item az')
            ->assertJsonPath('data.total_minor', 3015)->assertJsonPath('data.discount_minor', 0);
    }

    #[DataProvider('badFields')]
    public function test_invalid_input_never_writes_rows(string $path, mixed $value): void
    {
        Sanctum::actingAs($this->customer);
        $data = $this->body();
        data_set($data, $path, $value);
        $response = $this->postJson(self::URL, $data, ['Accept-Language' => 'az'])
            ->assertUnprocessable()->assertJsonPath('code', 'validation_failed')->assertHeader('Content-Language', 'az');
        $this->assertIsObject(json_decode($response->getContent())->errors);
        $this->assertDatabaseCount('orders', 0);
    }

    public static function badFields(): array
    {
        return [
            ['items', []], ['items', 'bad'], ['items.0', null], ['items.0.menu_item_id', -1],
            ['items.0.quantity', 0], ['items.0.quantity', 1.2], ['items.0.quantity', true], ['items.0.quantity', '2'],
            ['items.0.quantity', PHP_INT_MAX], ['items.0.note', []], ['items.0.note', "test\0note"],
            ['table_id', 99999], ['table_id', '1'], ['table_id', 0], ['coupon_id', false],
            ['items.0.price_minor', 1], ['items.0.unit_price_minor', 0], ['total_minor', 0],
            ['user_id', 1], ['restaurant_id', 1], ['status', 'paid'], ['discount_minor', 100],
        ];
    }

    public function test_private_history_is_newest_first_and_paginates_without_n_plus_one(): void
    {
        Sanctum::actingAs($this->customer);
        $id = $this->postJson(self::URL, $this->body())->assertCreated()->json('data.id');
        DB::enableQueryLog();
        $this->getJson(self::URL)->assertOk();
        $small = count(DB::getQueryLog());
        $order = (array) DB::table('orders')->first();
        unset($order['id']);
        DB::table('orders')->insert(array_fill(0, 20, $order));
        DB::flushQueryLog();
        $first = $this->getJson(self::URL)->assertOk()->assertJsonPath('meta.total', 21)->assertJsonCount(20, 'data');
        $this->assertSame($small, count(DB::getQueryLog()));
        DB::disableQueryLog();
        $this->assertSame(range(21, 2), array_column($first->json('data'), 'id'));
        $this->getJson(self::URL.'?page=2')->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.id', $id);
        foreach (['0', '9223372036854775807', '1.2'] as $page) {
            $this->getJson(self::URL.'?page='.$page)->assertUnprocessable();
        }
        foreach (['0', 'bad', '999999', '9223372036854775808'] as $number) {
            $this->getJson(self::URL.'/'.$number)->assertNotFound();
        }
    }

    public function test_history_and_detail_share_a_read_budget_that_resets_without_affecting_writes(): void
    {
        Sanctum::actingAs($this->customer);
        $id = $this->postJson(self::URL, $this->body())->assertCreated()->json('data.id');
        $detail = self::URL.'/'.$id;
        foreach (range(1, 60) as $i) {
            $this->getJson(self::URL)->assertOk();
            $this->getJson($detail)->assertOk();
        }
        foreach ([self::URL, $detail] as $url) {
            $this->getJson($url)->assertTooManyRequests()->assertHeader('Retry-After')
                ->assertJsonPath('code', 'rate_limited');
        }
        $this->postJson(self::URL, $this->body())->assertCreated();
        Sanctum::actingAs(User::factory()->create());
        $this->getJson(self::URL)->assertOk()->assertJsonCount(0, 'data');
        Sanctum::actingAs($this->customer);
        $this->travel(61)->seconds();
        $this->getJson($detail)->assertOk();
    }

    public function test_retry_returns_original_snapshot_and_current_status_even_after_menu_and_coupon_changes(): void
    {
        Sanctum::actingAs($this->customer);
        $key = (string) Str::uuid();
        $headers = ['Idempotency-Key' => $key];
        $payload = $this->body() + ['coupon_id' => $this->coupon()];
        $payload['items'][] = ['note' => null] + $payload['items'][0];
        $first = $this->postJson(self::URL, $payload, $headers)->assertCreated()->assertJsonMissingPath('data.request_key')->json();
        $this->item->forceFill(['price_minor' => 111, 'is_available' => false])->save();
        unset($payload['items'][1]['note']);
        $this->postJson(self::URL, $payload, ['Idempotency-Key' => strtoupper($key)])->assertCreated()->assertExactJson($first);
        foreach ([['coupon_id' => null], ['table_id' => 999], ['items' => array_reverse($payload['items'])], ['items' => $this->body()['items']]] as $change) {
            $this->postJson(self::URL, $change + $payload, $headers)->assertConflict();
        }
        $other = $payload;
        $other['items'][1]['quantity'] = 3;
        $this->postJson(self::URL, $other, $headers)->assertConflict();
        $id = $first['data']['id'];
        $url = self::URL.'/'.$id.'/cancel';
        $this->postJson($url)->assertOk()->assertJsonPath('data.status', 'cancelled');
        $this->postJson($url)->assertOk()->assertJsonPath('data.status', 'cancelled');
        $this->postJson(self::URL, $payload, $headers)->assertCreated()->assertJsonPath('data.status', 'cancelled');
        $this->assertDatabaseCount('orders', 1);
        $this->assertDatabaseCount('order_items', 2);
        $this->assertDatabaseHas('coupons', ['used_order_id' => $id, 'status' => 'used']);
        $this->assertDatabaseCount('payments', 0);
        $this->assertDatabaseCount('loyalty_order_credits', 0);
    }

    public function test_retry_key_is_optional_owner_scoped_and_never_in_response(): void
    {
        Sanctum::actingAs($this->customer);
        foreach (['not-uuid', '', str_repeat('1', 80)] as $bad) {
            $this->postJson(self::URL, $this->body(), ['Idempotency-Key' => $bad])->assertUnprocessable();
        }
        $headers = ['Idempotency-Key' => (string) Str::uuid()];
        $this->postJson(self::URL, $this->body(), $headers)->assertCreated();
        $this->postJson(self::URL, $this->body())->assertCreated();
        $this->postJson(self::URL, $this->body())->assertCreated();
        Sanctum::actingAs(User::factory()->create());
        $this->postJson(self::URL, $this->body(), $headers)->assertCreated();
        $this->getJson(self::URL)->assertOk()->assertJsonCount(1, 'data')->assertJsonMissingPath('data.0.request_key');
        $this->assertDatabaseCount('orders', 4);
    }

    public function test_cancel_hides_other_orders_and_limits_requests_per_customer(): void
    {
        $this->postJson(self::URL.'/1/cancel')->assertUnauthorized();
        Sanctum::actingAs($this->customer);
        $id = $this->postJson(self::URL, $this->body())->assertCreated()->json('data.id');
        $url = self::URL.'/'.$id.'/cancel';
        Sanctum::actingAs(User::factory()->create());
        $this->postJson(self::URL.'/9223372036854775808/cancel')->assertNotFound();
        foreach (range(1, 19) as $n) {
            $this->postJson($url)->assertNotFound();
        }
        $this->postJson($url)->assertTooManyRequests()->assertHeader('Retry-After');
        $this->assertDatabaseHas('orders', ['id' => $id, 'status' => 'created']);
        Sanctum::actingAs($this->customer);
        $response = $this->postJson($url)->assertOk();
        $this->assertStringContainsString('no-store', $response->headers->get('Cache-Control'));
    }

    public function test_order_create_limit_is_per_customer_and_does_not_block_reads(): void
    {
        Sanctum::actingAs($this->customer);
        foreach (range(1, 20) as $attempt) {
            $this->postJson(self::URL, [])->assertUnprocessable();
        }
        $this->postJson(self::URL, $this->body())->assertTooManyRequests()->assertHeader('Retry-After')->assertJsonPath('code', 'rate_limited');
        $this->getJson(self::URL)->assertOk();
        Sanctum::actingAs(User::factory()->create());
        $this->postJson(self::URL, $this->body())->assertCreated();
    }
}
