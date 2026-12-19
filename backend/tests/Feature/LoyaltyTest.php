<?php

namespace Tests\Feature;

use App\Enums\OrderStatus;
use App\Models\DiningTable;
use App\Models\User;
use App\Services\Orders\Loyalty;
use Carbon\CarbonImmutable;
use Illuminate\Database\QueryException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Laravel\Sanctum\Sanctum;
use RuntimeException;
use Tests\Support\RestaurantFixtures;
use Tests\TestCase;

final class LoyaltyTest extends TestCase
{
    use RefreshDatabase;
    use RestaurantFixtures;

    private User $buyer;

    private DiningTable $table;

    private Loyalty $loyalty;

    private const URL = '/api/v1/me/loyalty';

    private const COUPONS = '/api/v1/me/coupons';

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
        $this->travelTo(CarbonImmutable::parse('2026-12-19 12:00:01.123456 UTC'));
        $this->buyer = User::factory()->create();
        $this->table = $this->tableFixture($this->restaurantFixture());
        $this->loyalty = app(Loyalty::class);
    }

    private function order(string $status = 'paid', int $gross = 3000, ?User $buyer = null): int
    {
        return DB::table('orders')->insertGetId([
            'user_id' => ($buyer ?? $this->buyer)->id, 'restaurant_id' => $this->table->restaurant_id,
            'table_id' => $this->table->id, 'table_number' => $this->table->number, 'status' => $status,
            'subtotal_minor' => $gross + 100, 'discount_minor' => 100, 'coupon_minor' => 0, 'total_minor' => $gross,
            'created_at' => now(), 'updated_at' => now(),
        ]);
    }

    private function earn(int $times): int
    {
        foreach (range(1, $times) as $i) {
            $id = $this->order();
            $this->loyalty->synchronize($id);
            $this->loyalty->synchronize($id);
        }

        return $id;
    }

    private function progress(int $expected): void
    {
        $response = $this->getJson(self::URL.'?user_id=0', ['Accept-Language' => 'en'])->assertOk()
            ->assertHeader('Content-Language', 'en')->assertExactJson(['data' => [
                'qualifying_payments_count' => $expected, 'required_payments' => 10,
                'min_payment_minor' => 3000, 'coupon_amount_minor' => 500,
            ]]);
        $this->assertStringContainsString('no-store', $response->headers->get('Cache-Control'));
    }

    public function test_progress_is_private_and_read_only_with_zero_default(): void
    {
        $this->getJson(self::URL)->assertUnauthorized();
        Sanctum::actingAs($this->buyer);
        $this->progress(0);
        $this->assertDatabaseCount('loyalty_progress', 0);
        $this->earn(7);
        $this->progress(7);
        $other = User::factory()->create();
        Sanctum::actingAs($other);
        $this->progress(0);
        $this->loyalty->synchronize($this->order(buyer: $other));
        $this->progress(1);
        $this->assertSame(7, $this->loyalty->count($this->buyer));
    }

    public function test_only_qualifying_success_edges_are_credited(): void
    {
        foreach (OrderStatus::cases() as $status) {
            if ($status !== OrderStatus::Paid) {
                $this->loyalty->synchronize($this->order($status->value));
            }
        }
        $this->loyalty->synchronize($this->order(gross: 2999));
        $this->assertDatabaseCount('loyalty_order_credits', 0);
        $this->assertDatabaseCount('loyalty_progress', 0);
        $this->loyalty->synchronize($this->order(gross: 3001));
        $this->assertSame(1, $this->loyalty->count($this->buyer));
    }

    public function test_tenth_issues_once_resets_and_next_cycle_counts_before_coupon(): void
    {
        Sanctum::actingAs($this->buyer);
        $this->earn(9);
        $this->progress(9);
        $this->assertDatabaseCount('coupons', 0);
        $tenth = $this->earn(1);
        $this->progress(0);
        $coupon = DB::table('coupons')->sole();
        $this->assertSame($tenth, $coupon->earned_order_id);
        $this->assertSame($this->buyer->id, $coupon->user_id);
        $this->assertSame(500, $coupon->amount_minor);
        $this->assertTrue(CarbonImmutable::parse($coupon->expires_at)->equalTo(now()->addDays(90)));
        $this->getJson(self::COUPONS)->assertJsonPath('data.0.status', 'active');
        $item = $this->itemFixture($this->categoryFixture($this->table->restaurant), ['price_minor' => 3000]);
        $body = ['coupon_id' => $coupon->id, 'table_id' => $this->table->id, 'items' => [['menu_item_id' => $item->id, 'quantity' => 1]]];
        $created = $this->postJson('/api/v1/orders', $body)->assertCreated()->assertJsonPath('data.total_minor', 2500);
        $this->postJson('/api/v1/orders', $body)->assertUnprocessable();
        $this->progress(0);
        $id = $created->json('data.id');
        DB::table('orders')->where('id', $id)->update(['status' => 'paid']);
        $this->loyalty->synchronize($id);
        $this->loyalty->synchronize($tenth);
        $this->progress(1);
        $this->earn(9);
        $this->progress(0);
        $this->assertDatabaseCount('loyalty_order_credits', 20);
        $this->assertDatabaseCount('coupons', 2);
        $this->getJson(self::COUPONS)->assertJsonPath('data.0.status', 'active')->assertJsonPath('data.1.status', 'used');
    }

    public function test_exact_expiry_and_cap_of_real_earned_coupons(): void
    {
        Sanctum::actingAs($this->buyer);
        $this->earn(20);
        $item = $this->itemFixture($this->categoryFixture($this->table->restaurant), ['price_minor' => 200]);
        $body = ['table_id' => $this->table->id, 'items' => [['menu_item_id' => $item->id, 'quantity' => 1]]];
        $end = CarbonImmutable::now()->addDays(90);
        $this->travelTo($end->subMicrosecond());
        $this->postJson('/api/v1/orders', ['coupon_id' => 1] + $body)->assertCreated()
            ->assertJsonPath('data.coupon_minor', 200)->assertJsonPath('data.total_minor', 0);
        $this->travelTo($end);
        $this->postJson('/api/v1/orders', ['coupon_id' => 2] + $body)->assertUnprocessable();
        $this->getJson(self::COUPONS)->assertJsonPath('data.0.status', 'expired')->assertJsonPath('data.1.status', 'used');
    }

    public function test_reversal_is_once_only_and_never_negative_even_after_reset(): void
    {
        $id = $this->earn(10);
        DB::table('orders')->where('id', $id)->update(['status' => 'refunded']);
        $this->loyalty->synchronize($id);
        $this->assertSame(0, $this->loyalty->count($this->buyer));
        $this->assertDatabaseCount('coupons', 1);
        $next = $this->earn(3);
        $this->loyalty->synchronize($id);
        $this->loyalty->synchronize($this->order('refunded'));
        $this->assertSame(3, $this->loyalty->count($this->buyer));
        DB::table('orders')->where('id', $next)->update(['status' => 'refunded']);
        $this->loyalty->synchronize($next);
        $this->loyalty->synchronize($next);
        $this->assertSame(2, $this->loyalty->count($this->buyer));
    }

    public function test_staff_cancellation_reverses_a_real_credit_not_an_uncounted_order(): void
    {
        $venue = $this->table->restaurant;
        $staff = User::factory()->create(['role' => 'staff', 'restaurant_id' => $venue->id]);
        $staff->staffRestaurants()->attach($venue, ['role' => 'kitchen']);
        Sanctum::actingAs($staff);
        $id = $this->earn(2);
        DB::table('orders')->where('id', $id)->update(['status' => 'accepted']);
        foreach ([$this->order('created'), $id] as $order) {
            $this->patchJson('/api/v1/staff/orders/'.$order.'/status', ['status' => 'cancelled'])->assertOk();
        }
        $this->loyalty->synchronize($id);
        $this->assertSame(1, $this->loyalty->count($this->buyer));
        $this->assertSame(1, DB::table('loyalty_order_credits')->whereNotNull('reversed_at')->count());
    }

    public function test_failed_coupon_write_leaves_nine_credits_and_retry_succeeds(): void
    {
        $this->earn(9);
        $id = $this->order();
        DB::statement("CREATE TRIGGER fail_coupon BEFORE INSERT ON coupons BEGIN SELECT RAISE(ABORT, 'fixture'); END");
        try {
            $this->loyalty->synchronize($id);
            $this->fail('Must abort');
        } catch (QueryException) {
            $this->assertSame(9, $this->loyalty->count($this->buyer));
            $this->assertDatabaseCount('loyalty_order_credits', 9);
        }
        DB::statement('DROP TRIGGER fail_coupon');
        $this->loyalty->synchronize($id);
        $this->assertDatabaseCount('coupons', 1);
        $this->assertSame(0, $this->loyalty->count($this->buyer));
    }

    public function test_nonempty_rollback_refused(): void
    {
        $this->earn(1);
        $this->expectException(RuntimeException::class);
        $this->expectExceptionMessage('nonempty loyalty storage');
        (require database_path('migrations/2026_12_19_000004_create_loyalty_progress.php'))->down();
    }
}
