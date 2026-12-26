<?php

namespace Tests\Feature;

use App\Enums\OrderStatus;
use App\Models\User;
use App\Services\Orders\CreateOrder;
use App\Services\Push\LogPushProvider;
use App\Services\Push\PushProvider;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Crypt;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Mockery;
use RuntimeException;
use Tests\Support\RestaurantFixtures;
use Tests\TestCase;

final class PushTokenTest extends TestCase
{
    use RefreshDatabase;
    use RestaurantFixtures;

    private const PATH = '/api/v1/me/push-token';

    private const DEVICE = 'synthetic-private-fixture';

    private const BODY = ['platform' => 'android', 'device_token' => self::DEVICE];

    protected function beforeRefreshingDatabase(): void
    {
        $this->assertTrue(app()->environment('testing'));
        $this->assertSame('sqlite', config('database.default'));
        $this->assertSame(':memory:', config('database.connections.sqlite.database'));
        $this->assertContains(config('database.connections.sqlite.url'), [null, '']);
        $this->assertSame('array', config('cache.default'));
    }

    private function bearer(string $bearer): static
    {
        $this->app['auth']->forgetGuards();
        $this->flushHeaders();

        return $this->withToken($bearer);
    }

    public function test_disabled_unknown_and_production_log_cannot_register_or_send(): void
    {
        Log::spy();
        $token = User::factory()->create()->createToken('customer')->plainTextToken;
        $this->postJson(self::PATH, self::BODY)->assertUnauthorized();
        $this->deleteJson(self::PATH)->assertUnauthorized();
        foreach (['none', 'missing', 'log'] as $driver) {
            config(['push.driver' => $driver]);
            if ($driver === 'log') {
                $this->app->detectEnvironment(fn () => 'production');
            }
            $this->bearer($token)->postJson(self::PATH, self::BODY)->assertServiceUnavailable()->assertDontSee(self::DEVICE);
            (new LogPushProvider)->orderChanged(1);
        }
        Log::shouldNotHaveReceived('info');
        $this->assertDatabaseCount('push_devices', 0);
    }

    public function test_registration_is_session_bound_encrypted_rotatable_and_removed_on_revocation(): void
    {
        config(['push.driver' => 'log']);
        $user = User::factory()->create();
        $first = $user->createToken('one')->plainTextToken;
        $second = $user->createToken('two')->plainTextToken;
        $foreign = User::factory()->create()->createToken('other')->plainTextToken;
        for ($i = 0; $i < 2; $i++) {
            $this->bearer($first)->postJson(self::PATH, self::BODY)->assertNoContent();
        }
        $row = DB::table('push_devices')->sole();
        $this->assertFalse(str_contains(json_encode($row), self::DEVICE));
        $this->assertTrue(hash_equals(self::DEVICE, Crypt::decryptString($row->encrypted_token)));
        $this->bearer($second)->postJson(self::PATH, self::BODY)->assertConflict();
        $this->bearer($foreign)->postJson(self::PATH, self::BODY)->assertConflict()->assertDontSee(self::DEVICE);
        $this->bearer($foreign)->deleteJson(self::PATH)->assertNoContent();
        $this->assertDatabaseCount('push_devices', 1);
        $this->bearer($first)->postJson(self::PATH, ['platform' => 'ios', 'device_token' => self::DEVICE.'-new'])->assertNoContent();
        $this->assertSame('ios', DB::table('push_devices')->sole()->platform);
        $this->bearer($second)->postJson(self::PATH, self::BODY)->assertNoContent();
        $this->assertDatabaseCount('push_devices', 2);
        config(['push.driver' => 'none']);
        $this->bearer($first)->deleteJson(self::PATH)->assertNoContent();
        $this->bearer($first)->deleteJson(self::PATH)->assertNoContent();
        $this->assertDatabaseCount('push_devices', 1);
        $this->bearer($second)->postJson('/api/v1/auth/logout')->assertNoContent();
        $this->assertDatabaseCount('push_devices', 0);
        $this->bearer($second)->deleteJson(self::PATH)->assertUnauthorized();
        config(['push.driver' => 'log']);
        $this->bearer($first)->postJson(self::PATH, self::BODY)->assertNoContent();
        $this->bearer($first)->deleteJson('/api/v1/me')->assertNoContent();
        $this->assertDatabaseCount('push_devices', 0);
    }

    public function test_roles_and_invalid_untrusted_bodies_never_register(): void
    {
        config(['push.driver' => 'log']);
        foreach (['staff', 'admin'] as $role) {
            $token = User::factory()->create(['role' => $role])->createToken('staff')->plainTextToken;
            $this->bearer($token)->postJson(self::PATH, self::BODY)->assertForbidden();
            $this->bearer($token)->deleteJson(self::PATH)->assertForbidden();
        }
        $token = User::factory()->create()->createToken('customer')->plainTextToken;
        foreach ([['user_id' => 5], ['platform' => 'web'], ['device_token' => 'short'], ['device_token' => str_repeat('x', 4097)],
            ['device_token' => [self::DEVICE]], ['device_token' => self::DEVICE."\n"], ['device_token' => ' '.self::DEVICE]] as $override) {
            $this->bearer($token)->postJson(self::PATH, $override + self::BODY)->assertUnprocessable()->assertDontSee(self::DEVICE);
        }
        $this->assertDatabaseCount('push_devices', 0);
    }

    public function test_customer_write_budget_also_applies_to_removal(): void
    {
        config(['push.driver' => 'log']);
        $this->freezeTime();
        $bearer = User::factory()->create()->createToken('customer')->plainTextToken;
        for ($i = 0; $i < 12; $i++) {
            $this->bearer($bearer)->postJson(self::PATH, self::BODY)->assertNoContent();
        }
        $this->bearer($bearer)->deleteJson(self::PATH)->assertTooManyRequests()->assertHeader('Retry-After');
    }

    public function test_only_committed_status_changes_for_opted_in_customers_emit_fixed_signals(): void
    {
        config(['push.driver' => 'log']);
        $user = User::factory()->create();
        $restaurant = $this->restaurantFixture();
        $table = $this->tableFixture($restaurant);
        $item = $this->itemFixture($this->categoryFixture($restaurant));
        $other = User::factory()->create()->createToken('other')->plainTextToken;
        $this->bearer($other)->postJson(self::PATH, self::BODY)->assertNoContent();
        $token = $user->createToken('owner')->plainTextToken;
        $this->bearer($token)->postJson(self::PATH, ['device_token' => self::DEVICE.'-owner'] + self::BODY)->assertNoContent();
        Log::spy();
        $order = app(CreateOrder::class)->execute($user, ['table_id' => $table->id,
            'items' => [['menu_item_id' => $item->id, 'quantity' => 1]]], 'az');
        DB::beginTransaction();
        $order->status = OrderStatus::Paid;
        $order->save();
        Log::shouldNotHaveReceived('info');
        DB::rollBack();
        $order->refresh();
        DB::transaction(function () use ($order): void {
            $order->status = OrderStatus::Paid;
            $order->save();
            Log::shouldNotHaveReceived('info');
        });
        $order->touch();
        $this->bearer($token)->postJson('/api/v1/auth/logout')->assertNoContent();
        $order->status = OrderStatus::Accepted;
        $order->save();
        Log::shouldHaveReceived('info')->once()->with('Sandbox order update notification.');
        Log::shouldHaveReceived('info')->once();
    }

    public function test_transport_failure_does_not_reverse_committed_status(): void
    {
        config(['push.driver' => 'log']);
        $user = User::factory()->create();
        $token = $user->createToken('owner')->plainTextToken;
        $this->bearer($token)->postJson(self::PATH, self::BODY)->assertNoContent();
        $venue = $this->restaurantFixture();
        $order = app(CreateOrder::class)->execute($user, ['table_id' => $this->tableFixture($venue)->id,
            'items' => [['menu_item_id' => $this->itemFixture($this->categoryFixture($venue))->id, 'quantity' => 1]]], 'az');
        $provider = Mockery::mock(PushProvider::class);
        $provider->shouldReceive('enabled')->andReturnTrue();
        $provider->shouldReceive('orderChanged')->once()->andThrow(new RuntimeException(self::DEVICE));
        $this->app->instance(PushProvider::class, $provider);
        DB::transaction(function () use ($order): void {
            $order->status = OrderStatus::Paid;
            $order->save();
        });
        $this->assertSame(OrderStatus::Paid, $order->fresh()->status);
    }
}
