<?php

namespace Tests\Feature;

use App\Enums\OrderStatus;
use App\Events\OrderCreated;
use App\Events\OrderStatusChanged;
use App\Http\Resources\OrderResource;
use App\Jobs\PublishKitchenOrder;
use App\Models\Order;
use App\Models\Restaurant;
use App\Models\User;
use App\Services\Orders\CreateOrder;
use App\Services\Orders\StaffOrders;
use App\Services\Payments\Payments;
use Illuminate\Broadcasting\PrivateChannel;
use Illuminate\Contracts\Queue\ShouldBeEncrypted;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Bus;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Queue;
use Illuminate\Support\Str;
use Laravel\Sanctum\Sanctum;
use RuntimeException;
use Tests\Support\RestaurantFixtures;
use Tests\TestCase;

final class KitchenChannelTest extends TestCase
{
    use RefreshDatabase;
    use RestaurantFixtures;

    private const URL = '/broadcasting/auth';

    private Restaurant $venue;

    private User $staff;

    private array $body;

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
        $this->venue = $this->restaurantFixture();
        $this->staff = User::factory()->create(['role' => 'staff', 'restaurant_id' => $this->venue->id]);
        $this->staff->staffRestaurants()->attach($this->venue, ['role' => 'kitchen']);
        $this->body = ['channel_name' => 'private-restaurant.'.$this->venue->id.'.orders', 'socket_id' => '123.456'];
        config(['broadcasting.default' => 'reverb', 'broadcasting.connections.reverb.key' => 'test-key',
            'broadcasting.connections.reverb.app_id' => 'test-id', 'broadcasting.connections.reverb.secret' => bin2hex(random_bytes(32)),
            'payments.provider' => 'fake']);
    }

    private function place(): Order
    {
        $item = $this->itemFixture($this->categoryFixture($this->venue));

        return app(CreateOrder::class)->execute(User::factory()->create(), [
            'table_id' => $this->tableFixture($this->venue)->id,
            'items' => [['menu_item_id' => $item->id, 'quantity' => 2, 'note' => 'Separate plate']],
        ], 'az');
    }

    private function payment(Order $order): int
    {
        return app(Payments::class)->open(User::findOrFail($order->user_id), (string) $order->id, (string) Str::uuid(), 'google_pay')->id;
    }

    public function test_root_auth_contract_is_post_only_bearer_only_and_private(): void
    {
        $this->post(self::URL, $this->body, ['Accept-Language' => 'ru'])->assertUnauthorized()->assertJsonPath('code', 'unauthenticated')->assertHeader('Content-Language', 'ru');
        $this->getJson(self::URL)->assertStatus(405);
        $this->postJson('/api/v1/broadcasting/auth', $this->body)->assertNotFound();
        $token = $this->staff->createToken('test')->plainTextToken;
        $first = $this->withToken($token)->postJson(self::URL, $this->body)->assertOk();
        $this->assertSame(['auth'], array_keys($first->json()));
        $this->assertTrue(str_starts_with($first->json('auth'), 'test-key:'));
        $this->assertStringContainsString('no-store', $first->headers->get('Cache-Control'));
        $second = $this->postJson(self::URL, ['socket_id' => '222.333'] + $this->body)->assertOk();
        $this->assertFalse(hash_equals($first->json('auth'), $second->json('auth')));
    }

    public function test_guests_admins_extra_memberships_stale_assignment_and_missing_pivot_are_forbidden(): void
    {
        foreach (['guest', 'admin'] as $role) {
            $user = User::factory()->create(['role' => $role, 'restaurant_id' => $this->venue->id]);
            $user->staffRestaurants()->attach($this->venue, ['role' => 'kitchen']);
            Sanctum::actingAs($user);
            $this->postJson(self::URL, $this->body)->assertForbidden()->assertJsonMissingPath('auth');
        }
        $other = $this->restaurantFixture();
        $this->staff->staffRestaurants()->attach($other, ['role' => 'kitchen']);
        Sanctum::actingAs($this->staff);
        $this->postJson(self::URL, ['channel_name' => 'private-restaurant.'.$other->id.'.orders'] + $this->body)->assertForbidden();
        $this->postJson(self::URL, $this->body)->assertOk();
        DB::table('users')->where('id', $this->staff->id)->update(['restaurant_id' => $other->id]);
        $this->postJson(self::URL, $this->body)->assertForbidden();
        DB::table('users')->where('id', $this->staff->id)->update(['restaurant_id' => $this->venue->id]);
        $this->staff->staffRestaurants()->detach();
        $this->postJson(self::URL, $this->body)->assertForbidden();
    }

    public function test_exact_json_shape_and_private_channel_only(): void
    {
        Sanctum::actingAs($this->staff);
        foreach (['restaurant.1.orders', 'private-restaurant.0.orders', 'private-restaurant.01.orders', 'presence-restaurant.1.orders', 'private-restaurant.1', 'private-restaurant.1.orders ', "private-restaurant.1.orders\n", 'private-restaurant.1.users'] as $channel) {
            $this->postJson(self::URL, ['channel_name' => $channel] + $this->body)->assertUnprocessable()->assertJsonPath('code', 'validation_failed');
        }
        foreach ([1, 'a.1', '11', ' 1.2', str_repeat('1', 21).'.2', []] as $socket) {
            $this->postJson(self::URL, ['socket_id' => $socket] + $this->body)->assertUnprocessable();
        }
        $this->post(self::URL, $this->body)->assertUnprocessable();
        $this->postJson(self::URL, $this->body + ['user_id' => 1])->assertUnprocessable();
        $this->postJson(self::URL.'?callback=x', $this->body)->assertUnprocessable();
    }

    public function test_disabled_reverb_fails_closed_and_never_queues_to_log_driver(): void
    {
        Queue::fake();
        Sanctum::actingAs($this->staff);
        config(['broadcasting.default' => 'log']);
        $this->postJson(self::URL, $this->body)->assertStatus(503)->assertJsonMissingPath('auth');
        $order = $this->place();
        app(Payments::class)->apply($this->payment($order), 'succeeded');
        $this->assertSame(OrderStatus::Paid, $order->refresh()->status);
        Queue::assertNotPushed(PublishKitchenOrder::class);
    }

    public function test_authenticated_channel_requests_are_rate_limited(): void
    {
        Sanctum::actingAs($this->staff);
        foreach (range(1, 60) as $i) {
            $this->postJson(self::URL, $this->body)->assertOk();
        }
        $this->postJson(self::URL, $this->body)->assertStatus(429)->assertHeader('Retry-After');
    }

    public function test_only_committed_transitions_emit_encrypted_order_snapshots(): void
    {
        Queue::fake();
        $order = $this->place();
        $id = $this->payment($order);
        Queue::assertNotPushed(PublishKitchenOrder::class);
        DB::beginTransaction();
        try {
            app(Payments::class)->apply($id, 'succeeded');
            Queue::assertNotPushed(PublishKitchenOrder::class);
        } finally {
            DB::rollBack();
        }
        Queue::assertNotPushed(PublishKitchenOrder::class);
        app(Payments::class)->apply($id, 'succeeded');
        app(Payments::class)->apply($id, 'succeeded');
        Queue::assertPushed(PublishKitchenOrder::class, 1);
        $expected = (new OrderResource($order->refresh()->load('items')))->resolve();
        $accepted = app(StaffOrders::class)->change($this->staff, (string) $order->id, OrderStatus::Accepted);
        $acceptedData = (new OrderResource($accepted))->resolve();
        app(Payments::class)->apply($id, 'refunded');
        app(Payments::class)->apply($id, 'refunded');
        Queue::assertPushed(PublishKitchenOrder::class, 3);
        Event::fake([OrderCreated::class, OrderStatusChanged::class]);
        foreach (Queue::pushed(PublishKitchenOrder::class) as $job) {
            $this->assertInstanceOf(ShouldBeEncrypted::class, $job);
            $job->handle();
        }
        Event::assertDispatchedTimes(OrderCreated::class, 1);
        Event::assertDispatchedTimes(OrderStatusChanged::class, 2);
        Event::assertDispatched(OrderCreated::class, fn ($e) => $e->broadcastWith() === $expected && $e->broadcastOn() instanceof PrivateChannel && $e->broadcastOn()->name === $this->body['channel_name'] && $e->broadcastAs() === 'OrderCreated');
        Event::assertDispatched(OrderStatusChanged::class, fn ($e) => $e->broadcastWith() === $acceptedData && $e->broadcastOn()->name === $this->body['channel_name'] && $e->broadcastAs() === 'OrderStatusChanged');
        Event::assertDispatched(OrderStatusChanged::class, fn ($e) => $e->broadcastWith()['status'] === 'refunded');
    }

    public function test_queue_outage_does_not_reject_a_committed_payment_or_staff_update(): void
    {
        $order = $this->place();
        $payment = $this->payment($order);
        Log::spy();
        Bus::shouldReceive('dispatch')->twice()->andThrow(new RuntimeException('private-fixture'));
        app(Payments::class)->apply($payment, 'succeeded');
        $this->assertSame(OrderStatus::Paid, $order->refresh()->status);
        app(StaffOrders::class)->change($this->staff, (string) $order->id, OrderStatus::Accepted);
        $this->assertSame(OrderStatus::Accepted, $order->refresh()->status);
        $this->assertDatabaseCount('payouts', 1);
        Log::shouldHaveReceived('warning')->with('Kitchen notification could not be queued.')->twice();
    }

    public function test_failed_payment_and_unpaid_cancellation_never_reach_the_kitchen(): void
    {
        Queue::fake();
        $order = $this->place();
        app(Payments::class)->apply($this->payment($order), 'failed');
        app(StaffOrders::class)->change($this->staff, (string) $order->id, OrderStatus::Cancelled);
        Queue::assertNotPushed(PublishKitchenOrder::class);
    }
}
