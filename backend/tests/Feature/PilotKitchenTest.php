<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Testing\PendingCommand;
use Laravel\Sanctum\Sanctum;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\Support\RestaurantFixtures;
use Tests\TestCase;

class PilotKitchenTest extends TestCase
{
    use RefreshDatabase;
    use RestaurantFixtures;

    private const PHONE = '+994500000091';

    private int $venue;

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
        $this->venue = $this->restaurantFixture()->id;
        $this->app['env'] = 'staging';
        config(['payments.provider' => 'fake', 'otp.sms_driver' => 'telegram', 'otp.allowlist' => ' '.self::PHONE.' ,']);
    }

    private function invoke(bool $create = false, bool $confirm = true): PendingCommand
    {
        $cmd = $this->artisan('pilot:kitchen', ['restaurant' => $this->venue, '--create' => $create])
            ->expectsQuestion('Reserved synthetic phone (+994...)', self::PHONE)
            ->doesntExpectOutputToContain(self::PHONE);
        if ($create) {
            $cmd->expectsConfirmation("Create a new kitchen-only test user for restaurant {$this->venue}?", $confirm ? 'yes' : 'no');
        }

        return $cmd;
    }

    public function test_verify_never_creates_then_explicit_new_identity_has_real_staff_order_access(): void
    {
        $this->invoke()->assertFailed();
        $this->invoke(true, false)->assertFailed();
        $this->assertDatabaseCount('users', 0);
        $this->invoke(true)->assertSuccessful();
        $this->invoke()->assertSuccessful();
        $this->invoke(true)->assertFailed();
        $this->assertDatabaseCount('restaurant_staff', 1);
        $this->assertDatabaseCount('personal_access_tokens', 0);
        $this->assertDatabaseCount('otp_codes', 0);
        Sanctum::actingAs(User::sole());
        $this->getJson('/api/v1/staff/orders')->assertOk();
        $this->getJson('/api/v1/staff/menu')->assertOk()->assertJsonPath('data.role', 'kitchen');
        $this->postJson('/api/v1/staff/menu/items', [
            'category_id' => $this->categoryFixture(User::sole()->restaurant)->id,
            'price_minor' => 500,
            'is_available' => true,
            'name' => ['az' => 'Test'],
        ])->assertForbidden();
    }

    #[DataProvider('collisions')]
    public function test_refuses_partial_or_foreign_accounts_without_granting_anything(string $role, ?string $membership, bool $elsewhere): void
    {
        $id = $elsewhere ? $this->restaurantFixture()->id : null;
        $user = User::factory()->create(['phone' => self::PHONE, 'role' => $role, 'restaurant_id' => $id]);
        if ($membership) {
            $user->staffRestaurants()->attach($this->venue, ['role' => $membership]);
        }
        $before = $user->refresh()->getRawOriginal();
        $this->invoke()->assertFailed();
        $this->invoke(true)->assertFailed();
        $this->assertTrue($before === $user->refresh()->getRawOriginal());
        $this->assertDatabaseCount('restaurant_staff', $membership ? 1 : 0);
        if ($membership) {
            $this->assertSame($membership, DB::table('restaurant_staff')->value('role'));
        }
    }

    public static function collisions(): array
    {
        return [['guest', null, false], ['guest', 'kitchen', false], ['staff', 'kitchen', true], ['admin', 'owner', false]];
    }

    public function test_refuses_inactive_venue_pending_otp_and_rolls_back_failed_membership(): void
    {
        DB::table('restaurants')->update(['status' => 'draft']);
        $this->invoke(true)->assertFailed();
        DB::table('restaurants')->update(['status' => 'active']);
        DB::table('otp_codes')->insert(['phone' => self::PHONE, 'code_hash' => 'fixture', 'expires_at' => now()->addMinute()]);
        $this->invoke(true)->assertFailed();
        DB::table('otp_codes')->update(['consumed_at' => now()]);
        DB::statement("CREATE TRIGGER fail_pivot BEFORE INSERT ON restaurant_staff BEGIN SELECT RAISE(ABORT, 'pivot'); END");
        $this->invoke(true)->assertFailed();
        $this->assertDatabaseCount('users', 0);
        $this->assertDatabaseCount('restaurant_staff', 0);
    }

    public function test_fails_closed_outside_the_reserved_staging_mode(): void
    {
        $args = ['restaurant' => $this->venue, '--create' => true];
        $this->artisan('pilot:kitchen', ['restaurant' => '1e0'])->assertExitCode(2);
        $this->artisan('pilot:kitchen', $args + ['--no-interaction' => true])->assertFailed();
        $this->app['env'] = 'production';
        $this->artisan('pilot:kitchen', $args)->assertFailed();
        $this->app['env'] = 'staging';
        config(['otp.allowlist' => null]);
        $this->artisan('pilot:kitchen', $args)->assertFailed();
        config(['otp.allowlist' => 'not-approved']);
        $this->invoke()->assertFailed();
        config(['otp.sms_driver' => 'none']);
        $this->artisan('pilot:kitchen', $args)->assertFailed();
        config(['otp.sms_driver' => 'telegram', 'payments.provider' => 'none']);
        $this->artisan('pilot:kitchen', $args)->assertFailed();
        $this->assertDatabaseCount('users', 0);
    }
}
