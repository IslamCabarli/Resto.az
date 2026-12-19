<?php

namespace Tests\Feature;

use App\Enums\OrderStatus;
use App\Models\Order;
use App\Models\Restaurant;
use App\Models\User;
use App\Services\Orders\CreateOrder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Laravel\Sanctum\Sanctum;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\Support\RestaurantFixtures;
use Tests\TestCase;

class StaffOrderTest extends TestCase
{
    use RefreshDatabase;
    use RestaurantFixtures;

    private const URL = '/api/v1/staff/orders';

    private Restaurant $venue;

    private User $staff;

    private Order $order;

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
        $this->freezeTime();
        $this->venue = $this->restaurantFixture();
        $this->staff = User::factory()->create(['role' => 'staff', 'restaurant_id' => $this->venue->id]);
        $this->staff->staffRestaurants()->attach($this->venue, ['role' => 'kitchen']);
        $this->order = $this->place($this->venue);
    }

    private function place(Restaurant $venue): Order
    {
        $item = $this->itemFixture($this->categoryFixture($venue));

        return app(CreateOrder::class)->execute(User::factory()->create(), [
            'table_id' => $this->tableFixture($venue, ['number' => 1 + DB::table('tables')->count()])->id,
            'items' => [['menu_item_id' => $item->id, 'quantity' => 2, 'note' => 'Separate plate']],
        ], 'az');
    }

    private function url(?Order $order = null): string
    {
        return self::URL.'/'.($order ?? $this->order)->id.'/status';
    }

    public function test_rejects_missing_auth_and_wrong_role_before_invalid_status_or_id_lookup(): void
    {
        $this->getJson(self::URL)->assertUnauthorized();
        $this->patchJson($this->url(), [])->assertUnauthorized();
        foreach (['guest', 'admin'] as $role) {
            $user = User::factory()->create(['role' => $role, 'restaurant_id' => $this->venue->id]);
            $user->staffRestaurants()->attach($this->venue, ['role' => 'kitchen']);
            Sanctum::actingAs($user);
            $this->getJson(self::URL.'?status=unknown')->assertForbidden()->assertJsonPath('code', 'forbidden');
            $this->patchJson($this->url(), [])->assertForbidden();
        }
    }

    public function test_membership_and_current_account_assignment_must_match(): void
    {
        Sanctum::actingAs($this->staff);
        $this->staff->staffRestaurants()->detach();
        $this->getJson(self::URL)->assertForbidden();
        $this->patchJson($this->url(), ['status' => 'cancelled'])->assertForbidden();
        $other = $this->restaurantFixture();
        $this->staff->staffRestaurants()->attach($other, ['role' => 'kitchen']);
        $this->getJson(self::URL)->assertForbidden();
        $this->staff->staffRestaurants()->attach($this->venue, ['role' => 'manager']);
        // Simulate reassignment after Sanctum resolved the old user object.
        DB::table('users')->where('id', $this->staff->id)->update(['restaurant_id' => $other->id]);
        $this->patchJson($this->url(), ['status' => 'cancelled'])->assertForbidden();
        $this->getJson(self::URL)->assertForbidden();
        $this->assertSame(OrderStatus::Created, $this->order->refresh()->status);
    }

    public function test_constrains_both_routes_to_the_assigned_restaurant_even_with_a_second_membership(): void
    {
        $other = $this->restaurantFixture();
        $foreign = $this->place($other);
        $this->staff->staffRestaurants()->attach($other, ['role' => 'kitchen']);
        Sanctum::actingAs($this->staff);
        $data = $this->getJson(self::URL)->assertOk()->assertJsonCount(1, 'data')->json('data.0');
        $this->assertSame($this->order->id, $data['id']);
        $this->assertSame(['id', 'status', 'restaurant_id', 'table', 'items', 'subtotal_minor', 'discount_minor', 'coupon_minor', 'total_minor', 'created_at'], array_keys($data));
        $this->assertSame(['id', 'number'], array_keys($data['table']));
        $this->assertSame(['menu_item_id', 'name', 'quantity', 'unit_price_minor', 'note'], array_keys($data['items'][0]));
        $this->assertSame('Separate plate', $data['items'][0]['note']);
        $this->patchJson($this->url($foreign), ['status' => 'cancelled'])->assertNotFound();
        $this->patchJson($this->url($foreign), ['status' => 'paid'])->assertNotFound();
        $this->getJson('/api/v1/orders/'.$this->order->id)->assertNotFound();
        $this->assertSame(OrderStatus::Created, $foreign->refresh()->status);
    }

    public function test_filter_is_optional_exact_and_newest_first_without_per_order_queries(): void
    {
        Sanctum::actingAs($this->staff);
        $paid = $this->place($this->venue);
        $paid->forceFill(['status' => 'paid'])->save();
        $latest = $this->place($this->venue);
        DB::enableQueryLog();
        $response = $this->getJson(self::URL)->assertOk();
        $this->assertStringContainsString('no-store', $response->headers->get('Cache-Control'));
        $this->assertSame(['data'], array_keys($response->json()));
        $this->assertSame([$latest->id, $paid->id, $this->order->id], array_column($response->json('data'), 'id'));
        $this->assertCount(1, array_filter(DB::getQueryLog(), fn ($query) => str_contains($query['query'], 'from "order_items"')));
        DB::disableQueryLog();
        $this->getJson(self::URL.'?status=paid')->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.id', $paid->id);
        $this->getJson(self::URL.'?status=served')->assertExactJson(['data' => []]);
    }

    public function test_query_and_json_validation_disallow_override_fields(): void
    {
        Sanctum::actingAs($this->staff);
        foreach (['?status=', '?status=unknown', '?status[]=paid', '?restaurant_id=3'] as $query) {
            $this->getJson(self::URL.$query)->assertUnprocessable()->assertJsonPath('code', 'validation_failed');
        }
        foreach ([[], ['status' => 'invalid'], ['status' => 1], ['status' => ['paid']], ['status' => 'cancelled', 'restaurant_id' => 1], ['status' => 'cancelled', 'kitchen' => true], ['status' => 'cancelled', 'total_minor' => 0]] as $data) {
            $this->patchJson($this->url(), $data)->assertUnprocessable();
        }
        $this->patchJson($this->url().'?status=cancelled', [])->assertUnprocessable();
        $this->patch($this->url(), ['status' => 'cancelled'], ['Accept' => 'application/json'])->assertUnprocessable();
        foreach (['0', 'abc', '-1', '9223372036854775808'] as $id) {
            $this->patchJson(self::URL.'/'.$id.'/status', ['status' => 'cancelled'])->assertNotFound();
        }
        $this->assertSame(OrderStatus::Created, $this->order->refresh()->status);
    }

    #[DataProvider('transitions')]
    public function test_http_transition(string $role, string $from, string $to, bool $allowed): void
    {
        DB::table('restaurant_staff')->where('user_id', $this->staff->id)->update(['role' => $role]);
        $this->order->forceFill(['status' => $from])->save();
        $original = $this->order->refresh()->getRawOriginal();
        $this->travel(2)->seconds();
        Sanctum::actingAs($this->staff);
        $result = $this->patchJson($this->url(), ['status' => $to], ['Accept-Language' => 'ru']);
        $result->assertHeader('Content-Language', 'ru');
        if ($allowed) {
            $result->assertOk()->assertJsonPath('data.status', $to)->assertJsonPath('data.items.0.note', 'Separate plate');
            $this->assertSame($to, $this->order->refresh()->status->value);
            $this->assertSame($original['total_minor'], $this->order->total_minor);
        } else {
            $result->assertConflict()->assertJsonPath('code', 'conflict');
            $this->assertSame($original, $this->order->refresh()->getRawOriginal());
        }
    }

    public static function transitions(): iterable
    {
        foreach (['kitchen', 'owner', 'manager'] as $role) {
            foreach ([['created', 'cancelled'], ['paid', 'accepted'], ['paid', 'cancelled'], ['accepted', 'preparing'], ['preparing', 'ready'], ['ready', 'served']] as [$from,$to]) {
                yield "$role $from to $to" => [$role, $from, $to, true];
            }
            yield "$role kitchen cancellation" => [$role, 'accepted', 'cancelled', $role === 'kitchen'];
            foreach ([['created', 'paid'], ['paid', 'refunded'], ['accepted', 'refunded'], ['served', 'created'], ['paid', 'ready'], ['accepted', 'accepted'], ['cancelled', 'accepted'], ['preparing', 'cancelled']] as [$from,$to]) {
                yield "$role rejects $from to $to" => [$role, $from, $to, false];
            }
        }
    }

    public function test_separate_staff_action_limits(): void
    {
        Sanctum::actingAs($this->staff);
        foreach (range(1, 60) as $n) {
            $this->patchJson($this->url(), [])->assertUnprocessable();
        }
        $this->patchJson($this->url(), ['status' => 'cancelled'])->assertTooManyRequests()->assertHeader('Retry-After');
        foreach (range(1, 120) as $n) {
            $this->getJson(self::URL.'?status=unknown')->assertUnprocessable();
        }
        $this->getJson(self::URL)->assertTooManyRequests()->assertHeader('Retry-After');
        $this->getJson('/api/v1/orders')->assertOk();
    }
}
