<?php

namespace Tests\Feature;

use App\Enums\OrderStatus;
use App\Jobs\ApplyPaymentNotice;
use App\Models\Order;
use App\Models\User;
use App\Services\Orders\CreateOrder;
use App\Services\Payments\PaymentProvider;
use App\Services\Payments\Payments;
use Illuminate\Contracts\Queue\ShouldBeEncrypted;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Queue;
use Illuminate\Support\Str;
use Illuminate\Testing\TestResponse;
use Laravel\Sanctum\Sanctum;
use PHPUnit\Framework\Attributes\DataProvider;
use Symfony\Component\HttpKernel\Exception\HttpExceptionInterface;
use Tests\Support\RestaurantFixtures;
use Tests\TestCase;

final class PaymentTest extends TestCase
{
    use RefreshDatabase;
    use RestaurantFixtures;

    private User $buyer;

    private Order $order;

    private string $key;

    private string $secret;

    private string $url;

    private const WEBHOOK = '/api/v1/webhooks/payment';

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
        $this->secret = bin2hex(random_bytes(32));
        config(['payments.webhook_secret' => $this->secret, 'payments.provider' => 'fake']);
        $this->buyer = User::factory()->create();
        $this->order = $this->place();
        $this->key = (string) Str::uuid();
        $this->url = '/api/v1/orders/'.$this->order->id.'/pay';
    }

    private function place(int $gross = 3333, int $coupon = 500): Order
    {
        $venue = $this->restaurantFixture();
        $item = $this->itemFixture($this->categoryFixture($venue), ['price_minor' => $gross]);
        $body = ['table_id' => $this->tableFixture($venue)->id, 'items' => [['menu_item_id' => $item->id, 'quantity' => 1]]];
        if ($coupon > 0) {
            $body['coupon_id'] = DB::table('coupons')->insertGetId(['user_id' => $this->buyer->id, 'amount_minor' => $coupon]);
        }

        return app(CreateOrder::class)->execute($this->buyer, $body, 'az');
    }

    private function open(?string $key = null, string $method = 'google_pay', ?string $url = null): TestResponse
    {
        return $this->postJson($url ?? $this->url, ['method' => $method], ['Idempotency-Key' => $key ?? $this->key]);
    }

    private function notice(?Order $order = null): array
    {
        $payment = app(Payments::class)->open($this->buyer, (string) ($order ?? $this->order)->id, $this->key, 'google_pay');

        return ['session_id' => $payment->provider_ref, 'amount_minor' => $payment->amount_minor, 'status' => 'succeeded', 'currency' => 'AZN'];
    }

    private function send(array $notice, ?string $signature = null): TestResponse
    {
        $raw = json_encode($notice, JSON_THROW_ON_ERROR | JSON_PRESERVE_ZERO_FRACTION);

        return $this->call('POST', self::WEBHOOK, [], [], [], [
            'CONTENT_TYPE' => 'application/json', 'HTTP_ACCEPT' => 'application/json',
            'HTTP_X_PAYMENT_SIGNATURE' => $signature ?? hash_hmac('sha256', $raw, $this->secret),
        ], $raw);
    }

    public function test_auth_and_ownership_precede_order_access(): void
    {
        $this->open()->assertUnauthorized();
        Sanctum::actingAs(User::factory()->create());
        $this->open()->assertNotFound();
        foreach (['99999', '-1', '0', '9223372036854775808', '1e2'] as $id) {
            $this->open(url: '/api/v1/orders/'.$id.'/pay')->assertNotFound();
        }
        $this->assertDatabaseCount('payments', 0);
    }

    public function test_idempotent_contract_and_single_pending_session(): void
    {
        Sanctum::actingAs($this->buyer);
        $result = $this->open()->assertOk();
        $this->assertStringContainsString('no-store', $result->headers->get('Cache-Control'));
        $payment = DB::table('payments')->sole();
        $this->assertTrue(Str::isUuid($payment->provider_ref));
        $this->assertNull($payment->raw_payload);
        $this->assertSame('pending', $payment->status);
        $result->assertExactJson(['data' => ['method' => 'google_pay', 'amount_minor' => 2833, 'payment_id' => $payment->id, 'client_payload' => ['provider' => 'fake', 'session_id' => $payment->provider_ref]]]);
        $this->open(strtoupper($this->key))->assertOk()->assertExactJson($result->json());
        $this->open(method: 'apple_pay')->assertConflict();
        $this->open((string) Str::uuid())->assertConflict();
        $this->assertDatabaseCount('payments', 1);
        $second = $this->place();
        $this->open(method: 'apple_pay', url: '/api/v1/orders/'.$second->id.'/pay')->assertOk()->assertJsonPath('data.method', 'apple_pay');
        $this->assertDatabaseCount('payments', 2);
        $this->assertSame(OrderStatus::Created, $this->order->refresh()->status);
        $this->assertDatabaseCount('payouts', 0);
    }

    public function test_only_created_orders_and_uuid_header_and_allowed_method(): void
    {
        Sanctum::actingAs($this->buyer);
        $this->postJson($this->url, ['method' => 'google_pay', 'key' => $this->key])->assertUnprocessable();
        $this->postJson($this->url, ['method' => 'google_pay'])->assertUnprocessable();
        $this->open('bad')->assertUnprocessable();
        $this->open(method: 'cash')->assertUnprocessable();
        foreach (['amount_minor' => 1, 'order_id' => 2, 'user_id' => 1, 'provider' => 'fake', 'status' => 'succeeded'] as $key => $value) {
            $this->postJson($this->url, ['method' => 'google_pay', $key => $value], ['Idempotency-Key' => $this->key])->assertUnprocessable();
        }
        foreach (OrderStatus::cases() as $status) {
            if ($status === OrderStatus::Created) {
                continue;
            }
            $this->order->status = $status;
            $this->order->save();
            $this->open()->assertConflict();
        }
        $this->assertDatabaseCount('payments', 0);
    }

    public function test_signed_notice_is_queued_without_payload_and_does_not_confirm_early(): void
    {
        Queue::fake();
        $body = $this->notice();
        $this->send($body)->assertStatus(202)->assertExactJson(['data' => ['accepted' => true]]);
        $this->assertSame(OrderStatus::Created, $this->order->refresh()->status);
        Queue::assertPushed(ApplyPaymentNotice::class, 1);
        Queue::assertPushed(ApplyPaymentNotice::class, function ($job) use ($body) {
            $this->assertInstanceOf(ShouldBeEncrypted::class, $job);
            $this->assertFalse(str_contains(serialize($job), $body['session_id']));
            $this->assertFalse(str_contains(serialize($job), $this->secret));

            return $job->status === 'succeeded';
        });
    }

    public function test_bad_signature_unknown_session_amount_or_shape_never_dispatches(): void
    {
        Queue::fake();
        $body = $this->notice();
        $this->postJson(self::WEBHOOK, $body)->assertUnauthorized();
        $this->send($body, str_repeat('0', 64))->assertUnauthorized();
        $this->send($body, hash_hmac('sha256', json_encode($body).' ', $this->secret))->assertUnauthorized();
        foreach ([['currency' => 'USD'], ['status' => 'paid'], ['amount_minor' => 2833.0], ['amount_minor' => '2833'], ['amount_minor' => 3333], ['amount_minor' => -1], ['session_id' => (string) Str::uuid()], ['session_id' => 'bad'], ['extra' => 1], ['status' => 'refunded']] as $invalid) {
            $this->send($invalid + $body)->assertUnprocessable();
        }
        config(['payments.webhook_secret' => null]);
        $this->send($body)->assertStatus(503);
        Queue::assertNothingPushed();
        $this->assertDatabaseCount('payouts', 0);
    }

    public function test_duplicate_webhooks_confirm_once_replay_is_stable_and_refund_offsets_once(): void
    {
        $body = $this->notice();
        foreach ([1, 2] as $i) {
            $this->send($body)->assertStatus(202);
        }
        $this->send(['status' => 'failed'] + $body)->assertStatus(202);
        $this->assertSame(OrderStatus::Paid, $this->order->refresh()->status);
        $this->assertDatabaseCount('payments', 1);
        $this->assertDatabaseHas('payments', ['status' => 'succeeded', 'raw_payload' => null]);
        $this->assertDatabaseCount('payouts', 1);
        $this->assertDatabaseHas('payouts', ['gross_minor' => 3333, 'commission_minor' => 166, 'restaurant_minor' => 3167, 'coupon_minor' => 500, 'status' => 'pending']);
        $this->assertDatabaseHas('loyalty_progress', ['user_id' => $this->buyer->id, 'qualifying_payments_count' => 1]);
        Sanctum::actingAs($this->buyer);
        $this->open()->assertOk()->assertJsonPath('data.client_payload.session_id', $body['session_id']);
        $this->open((string) Str::uuid())->assertConflict();
        $refund = app(PaymentProvider::class)->refund($body['session_id'], 2833);
        $this->assertSame('refunded', $refund->status);
        foreach ([1, 2] as $i) {
            $this->send(['status' => $refund->status] + $body)->assertStatus(202);
        }
        $this->send($body)->assertStatus(202);
        $this->assertSame(OrderStatus::Refunded, $this->order->refresh()->status);
        $this->assertDatabaseHas('payments', ['status' => 'refunded']);
        $this->assertDatabaseHas('loyalty_progress', ['user_id' => $this->buyer->id, 'qualifying_payments_count' => 0]);
        $this->assertDatabaseCount('payouts', 2);
        $this->assertDatabaseHas('payouts', ['gross_minor' => 3333, 'commission_minor' => 166, 'restaurant_minor' => 3167, 'coupon_minor' => 500, 'status' => 'reversed']);
    }

    public function test_baku_csv_distinguishes_posting_days_without_personal_fields(): void
    {
        $body = $this->notice();
        $this->send($body)->assertStatus(202);
        $this->send(['status' => 'refunded'] + $body)->assertStatus(202);
        DB::table('payouts')->where('status', 'pending')->update(['created_at' => '2026-12-18 19:59:59']);
        DB::table('payouts')->where('status', 'reversed')->update(['created_at' => '2026-12-18 20:00:00']);
        $id = $this->order->restaurant_id;
        $args = ['restaurant' => (string) $id, '--csv' => true];
        $this->assertSame(0, Artisan::call('payouts:summary', $args + ['--from' => '2026-12-19', '--to' => '2026-12-19']));
        $this->assertSame([
            'restaurant_id,from_baku,to_baku,timezone,currency,unit,kind,entries,gross_minor,commission_minor,restaurant_minor,coupon_minor,customer_minor,platform_minor',
            $id.',2026-12-19,2026-12-19,Asia/Baku,AZN,qepik,originals,0,0,0,0,0,0,0',
            $id.',2026-12-19,2026-12-19,Asia/Baku,AZN,qepik,reversals,1,3333,166,3167,500,2833,-334',
            $id.',2026-12-19,2026-12-19,Asia/Baku,AZN,qepik,net,-1,-3333,-166,-3167,-500,-2833,334',
        ], explode("\n", trim(Artisan::output())));
        $this->assertSame(0, Artisan::call('payouts:summary', $args));
        $this->assertStringContainsString($id.',,,Asia/Baku,AZN,qepik,net,0,0,0,0,0,0,0', Artisan::output());
        $this->artisan('payouts:summary', $args + ['--from' => '=1'])->assertExitCode(2);
    }

    private function approval(string $role = 'manager'): array
    {
        $id = $this->order->restaurant_id;
        $member = User::factory()->create(['role' => 'staff', 'restaurant_id' => $id]);
        DB::table('restaurant_staff')->insert(['restaurant_id' => $id, 'user_id' => $member->id, 'role' => $role]);

        return ['restaurant' => $id, 'order' => $this->order->id, '--approved-by' => $member->id,
            '--reason' => 'unavailable', '--confirm-sandbox' => true];
    }

    public function test_approved_refund_offsets_ledger_and_loyalty_once_for_paid_and_accepted(): void
    {
        foreach (['paid' => 'manager', 'accepted' => 'owner'] as $prior => $role) {
            $this->order = $this->place();
            $this->send($this->notice())->assertStatus(202);
            if ($prior === 'accepted') {
                DB::table('orders')->where('id', $this->order->id)->update(['status' => 'accepted']);
            }
            $args = $this->approval($role);
            $this->artisan('pilot:refund', $args)->assertSuccessful();
            $this->artisan('pilot:refund', $args)->assertFailed();
            $this->assertDatabaseHas('sandbox_refunds', ['restaurant_id' => $args['restaurant'], 'prior_status' => $prior,
                'amount_minor' => 2833, 'approved_by' => $args['--approved-by'], 'approver_role' => $role, 'reason' => 'unavailable']);
            $this->assertSame(OrderStatus::Refunded, $this->order->fresh()->status);
        }
        $this->assertDatabaseCount('sandbox_refunds', 2);
        $this->assertDatabaseCount('payouts', 4);
        $this->assertDatabaseHas('loyalty_progress', ['user_id' => $this->buyer->id, 'qualifying_payments_count' => 0]);
    }

    public function test_refund_fails_closed_for_wrong_scope_or_state_and_disabled_driver(): void
    {
        $args = $this->approval();
        $this->artisan('pilot:refund', $args)->assertFailed();
        $this->send($this->notice())->assertStatus(202);
        foreach ([['restaurant' => 99], ['--approved-by' => $this->buyer->id], ['--approved-by' => $this->approval('kitchen')['--approved-by']],
            ['--confirm-sandbox' => false], ['--reason' => 'free text'], ['order' => '0']] as $change) {
            $this->artisan('pilot:refund', $change + $args)->assertFailed();
        }
        DB::table('payouts')->update(['status' => 'settled']);
        $this->artisan('pilot:refund', $args)->assertFailed();
        DB::table('payouts')->update(['status' => 'pending']);
        DB::table('orders')->update(['status' => 'preparing']);
        $this->artisan('pilot:refund', $args)->assertFailed();
        DB::table('orders')->update(['status' => 'paid']);
        config(['payments.provider' => 'none']);
        $this->artisan('pilot:refund', $args)->assertFailed();
        config(['payments.provider' => 'fake']);
        $this->app->detectEnvironment(fn () => 'production');
        $this->artisan('pilot:refund', $args)->assertFailed();
        $this->assertDatabaseCount('sandbox_refunds', 0);
        $this->assertDatabaseCount('payouts', 1);
        $this->assertSame(OrderStatus::Paid, $this->order->fresh()->status);
    }

    public function test_refund_and_ledger_roll_back_if_the_journal_cannot_be_written(): void
    {
        $this->send($this->notice())->assertStatus(202);
        DB::statement("CREATE TRIGGER refuse_refund BEFORE INSERT ON sandbox_refunds BEGIN SELECT RAISE(ABORT, 'fixture'); END");
        $this->artisan('pilot:refund', $this->approval())->assertFailed();
        $this->assertSame(OrderStatus::Paid, $this->order->fresh()->status);
        $this->assertDatabaseCount('payouts', 1);
        $this->assertDatabaseHas('payments', ['status' => 'succeeded']);
        $this->assertDatabaseHas('loyalty_progress', ['user_id' => $this->buyer->id, 'qualifying_payments_count' => 1]);
    }

    public function test_summary_offsets_refunds_on_their_posting_day_and_keeps_the_original(): void
    {
        $body = $this->notice();
        $this->send($body)->assertStatus(202);
        DB::table('payouts')->update(['status' => 'settled']);
        $this->send(['status' => 'refunded'] + $body)->assertStatus(202);
        $this->send(['status' => 'refunded'] + $body)->assertStatus(202);
        $this->send($this->notice($this->place(3000, 0)))->assertStatus(202);
        DB::table('payouts')->where('status', 'settled')->update(['created_at' => '2026-12-18 20:00:00']);
        DB::table('payouts')->where('status', 'reversed')->update(['created_at' => '2026-12-19 19:59:59.999999']);
        $args = ['restaurant' => (string) $this->order->restaurant_id];
        $before = DB::table('payouts')->orderBy('id')->get();
        $zero = 'net entries=0 gross_minor=0 commission_minor=0 restaurant_minor=0 coupon_minor=0 customer_minor=0 platform_minor=0';
        $this->artisan('payouts:summary', $args + ['--from' => '2026-12-19', '--to' => '2026-12-19'])
            ->expectsOutput('restaurant_id='.$args['restaurant'].' period=2026-12-19..2026-12-19 timezone=Asia/Baku currency=AZN unit=qepik')
            ->expectsOutput('originals entries=1 gross_minor=3333 commission_minor=166 restaurant_minor=3167 coupon_minor=500 customer_minor=2833 platform_minor=-334')
            ->expectsOutput('reversals entries=1 gross_minor=3333 commission_minor=166 restaurant_minor=3167 coupon_minor=500 customer_minor=2833 platform_minor=-334')
            ->expectsOutput($zero)->assertSuccessful();
        $this->artisan('payouts:summary', $args)->expectsOutput($zero)->assertSuccessful();
        $this->assertEquals($before, DB::table('payouts')->orderBy('id')->get());

        DB::table('payouts')->where('status', 'reversed')->update(['created_at' => '2026-12-19 20:00:00']);
        $this->artisan('payouts:summary', $args + ['--from' => '2026-12-19', '--to' => '2026-12-19'])
            ->expectsOutput('net entries=1 gross_minor=3333 commission_minor=166 restaurant_minor=3167 coupon_minor=500 customer_minor=2833 platform_minor=-334')->assertSuccessful();
        $this->artisan('payouts:summary', $args + ['--from' => '2026-12-20', '--to' => '2026-12-20'])
            ->expectsOutput('net entries=-1 gross_minor=-3333 commission_minor=-166 restaurant_minor=-3167 coupon_minor=-500 customer_minor=-2833 platform_minor=334')->assertSuccessful();
        $this->artisan('payouts:summary', $args + ['--from' => '2026-12-19', '--to' => '2026-12-20'])
            ->expectsOutput($zero)->assertSuccessful();
        $this->artisan('payouts:summary', $args + ['--from' => '2024-02-29', '--to' => '2024-02-29'])
            ->expectsOutput($zero)->assertSuccessful();
    }

    public function test_summary_sums_stored_fees_not_five_percent_of_the_period(): void
    {
        $args = ['restaurant' => (string) $this->order->restaurant_id];
        $this->artisan('payouts:summary', $args)->expectsOutputToContain('net entries=0 gross_minor=0')->assertSuccessful();
        $this->send($this->notice())->assertStatus(202);
        $table = DB::table('tables')->where('restaurant_id', $this->order->restaurant_id)->first();
        $item = $this->order->items()->firstOrFail()->menu_item_id;
        DB::table('menu_items')->where('id', $item)->update(['price_minor' => 7]);
        $other = app(CreateOrder::class)->execute($this->buyer, ['table_id' => $table->id, 'items' => [['menu_item_id' => $item, 'quantity' => 1]]], 'az');
        $this->send($this->notice($other))->assertStatus(202);
        $this->artisan('payouts:summary', $args)
            ->expectsOutput('net entries=2 gross_minor=3340 commission_minor=166 restaurant_minor=3174 coupon_minor=500 customer_minor=2840 platform_minor=-334')->assertSuccessful();
        DB::table('payouts')->where('gross_minor', 7)->update(['commission_minor' => 1, 'restaurant_minor' => 6]);
        $this->artisan('payouts:summary', $args)->doesntExpectOutputToContain('gross_minor=')->assertFailed();
    }

    public function test_summary_rejects_ambiguous_restaurants_or_dates_instead_of_reporting_all_time(): void
    {
        foreach (['0', '01', '1e3', ' 1', '9223372036854775808'] as $id) {
            $this->artisan('payouts:summary', ['restaurant' => $id])->assertExitCode(2);
        }
        $this->artisan('payouts:summary', ['restaurant' => '9223372036854775807'])->expectsOutput('Restaurant not found.')->assertFailed();
        foreach ([['--from' => '2026-01-01'], ['--to' => '2026-01-01'], ['--from' => '2026-02-29', '--to' => '2026-04-01'], ['--from' => '2026-01-02', '--to' => '2026-01-01'], ['--from' => '2026-1-01', '--to' => '2026-01-01']] as $range) {
            $this->artisan('payouts:summary', ['restaurant' => (string) $this->order->restaurant_id] + $range)
                ->doesntExpectOutputToContain('gross_minor=')->assertExitCode(2);
        }
    }

    public static function amounts(): array
    {
        return [[1, 0, 0], [3000, 0, 150], [3333, 500, 166], [500, 500, 25]];
    }

    #[DataProvider('amounts')]
    public function test_gross_split_includes_platform_funded_coupons(int $gross, int $coupon, int $commission): void
    {
        $body = $this->notice($this->place($gross, $coupon));
        $this->assertSame($gross - $coupon, $body['amount_minor']);
        $this->send($body)->assertStatus(202);
        $row = DB::table('payouts')->sole();
        $this->assertSame($gross, $row->gross_minor);
        $this->assertSame($commission, $row->commission_minor);
        $this->assertSame($gross - $commission, $row->restaurant_minor);
        $this->assertSame($gross, $row->commission_minor + $row->restaurant_minor);
        $this->artisan('payouts:summary', ['restaurant' => (string) $row->restaurant_id])
            ->expectsOutput('net entries=1 gross_minor='.$gross.' commission_minor='.$commission.' restaurant_minor='.($gross - $commission).' coupon_minor='.$coupon.' customer_minor='.($gross - $coupon).' platform_minor='.($commission - $coupon))->assertSuccessful();
    }

    public function test_decline_allows_fresh_attempt_and_late_success_cannot_revive_it(): void
    {
        $body = $this->notice();
        $this->send(['status' => 'failed'] + $body)->assertStatus(202);
        $this->send($body)->assertStatus(202);
        $this->assertDatabaseHas('payments', ['status' => 'failed']);
        $this->assertDatabaseCount('payouts', 0);
        Sanctum::actingAs($this->buyer);
        $this->open((string) Str::uuid())->assertOk();
        $this->assertDatabaseCount('payments', 2);
    }

    public function test_unpaid_cancel_rejects_pending_and_paid_without_refunding(): void
    {
        Sanctum::actingAs($this->buyer);
        $url = '/api/v1/orders/'.$this->order->id.'/cancel';
        $body = $this->notice();
        $this->postJson($url)->assertConflict();
        $this->send($body)->assertStatus(202);
        $this->postJson($url)->assertConflict();
        $this->assertSame(OrderStatus::Paid, $this->order->refresh()->status);
        $this->assertDatabaseHas('payments', ['status' => 'succeeded']);
        $this->assertDatabaseCount('payouts', 1);
    }

    public function test_declined_attempt_allows_cancel_but_not_a_new_payment_afterwards(): void
    {
        Sanctum::actingAs($this->buyer);
        $body = $this->notice();
        $this->send(['status' => 'failed'] + $body)->assertStatus(202);
        $this->postJson('/api/v1/orders/'.$this->order->id.'/cancel')->assertOk()->assertJsonPath('data.status', 'cancelled');
        $this->open((string) Str::uuid())->assertConflict();
        $this->assertDatabaseCount('payments', 1);
        $this->assertDatabaseCount('payouts', 0);
    }

    public function test_cancelled_order_never_settles(): void
    {
        $body = $this->notice();
        $this->order->status = OrderStatus::Cancelled;
        $this->order->save();
        $this->send($body)->assertStatus(202);
        $this->assertSame(OrderStatus::Cancelled, $this->order->refresh()->status);
        $this->assertDatabaseCount('payouts', 0);
        $this->assertDatabaseCount('loyalty_progress', 0);
    }

    public function test_all_writes_roll_back_on_failed_ledger_write(): void
    {
        $body = $this->notice();
        DB::statement("CREATE TRIGGER block_payout BEFORE INSERT ON payouts BEGIN SELECT RAISE(ABORT, 'fixture'); END");
        $this->send($body)->assertStatus(503);
        $this->assertDatabaseHas('payments', ['status' => 'pending']);
        $this->assertSame(OrderStatus::Created, $this->order->refresh()->status);
        $this->assertDatabaseCount('loyalty_order_credits', 0);
        DB::statement('DROP TRIGGER block_payout');
        $this->send($body)->assertStatus(202);
        $this->assertDatabaseCount('payouts', 1);
    }

    public function test_simulation_route_is_absent_outside_local_or_staging_and_provider_is_fail_closed(): void
    {
        Sanctum::actingAs($this->buyer);
        $this->postJson('/api/v1/dev/payments/'.$this->key.'/complete')->assertNotFound();
        config(['payments.provider' => 'not-configured']);
        $this->open()->assertStatus(503);
        $this->assertDatabaseCount('payments', 0);
    }

    public function test_production_hides_all_sandbox_http_operations_and_rejects_queued_work(): void
    {
        $body = $this->notice();
        $provider = app(PaymentProvider::class);
        $paymentId = DB::table('payments')->sole()->id;
        Queue::fake();
        // Exercise the existing test route table as if cached before a deployment.
        $this->app->instance('env', 'production');
        try {
            foreach (['fake', 'none'] as $driver) {
                config(['payments.provider' => $driver]);
                $this->postJson($this->url, [])->assertNotFound()->assertJsonPath('code', 'not_found');
                $this->send($body)->assertNotFound();
                $this->postJson('/api/v1/dev/payments/'.$body['session_id'].'/complete')->assertNotFound();
            }
            config(['payments.provider' => 'fake']);
            Sanctum::actingAs($this->buyer);
            $this->open()->assertNotFound();
            foreach ([
                fn () => app(PaymentProvider::class),
                fn () => $provider->createSession(1, 100, 'google_pay', $this->key),
                fn () => $provider->status($body['session_id']),
                fn () => $provider->refund($body['session_id'], 2833),
                fn () => $provider->verifyWebhook('', ''),
                fn () => app()->call([new ApplyPaymentNotice($paymentId, 'succeeded'), 'handle']),
            ] as $blocked) {
                try {
                    $blocked();
                    $this->fail('Production accepted a sandbox operation.');
                } catch (HttpExceptionInterface $e) {
                    $this->assertSame(404, $e->getStatusCode());
                }
            }
            Queue::assertNothingPushed();
            $this->assertDatabaseCount('payments', 1);
            $this->assertDatabaseHas('payments', ['status' => 'pending']);
            $this->assertDatabaseCount('payouts', 0);
            $this->assertDatabaseCount('loyalty_order_credits', 0);
        } finally {
            $this->app->instance('env', 'testing');
        }
    }

    public function test_none_explicitly_disables_sandbox_and_wins_over_legacy_configuration(): void
    {
        $server = $_SERVER;
        $env = $_ENV;
        try {
            $_SERVER['PAYMENT_DRIVER'] = $_ENV['PAYMENT_DRIVER'] = 'none';
            $_SERVER['PAYMENT_PROVIDER'] = $_ENV['PAYMENT_PROVIDER'] = 'fake';
            config(['payments' => require config_path('payments.php')]);
        } finally {
            $_SERVER = $server;
            $_ENV = $env;
        }
        $this->assertSame('none', config('payments.provider'));
        Sanctum::actingAs($this->buyer);
        $this->open()->assertStatus(503);
        $this->assertDatabaseCount('payments', 0);
    }

    public function test_sandbox_status_is_read_only_and_follows_committed_payment_state(): void
    {
        $provider = app(PaymentProvider::class);
        $this->assertNull($provider->status('not-a-session'));
        $this->assertNull($provider->status((string) Str::uuid()));
        $body = $this->notice();
        $this->assertSame('pending', $provider->status($body['session_id'])->status);
        $this->send($body)->assertStatus(202);
        $paid = $provider->status($body['session_id']);
        $this->assertSame('succeeded', $paid->status);
        $this->assertSame(2833, $paid->amountMinor);
        $this->send(['status' => 'refunded'] + $body)->assertStatus(202);
        $this->assertSame('refunded', $provider->status($body['session_id'])->status);
        $this->assertDatabaseCount('payouts', 2);
    }

    public function test_failed_job_can_be_retried_without_duplicate_postings_or_secret_diagnostics(): void
    {
        $this->notice();
        $job = new ApplyPaymentNotice(DB::table('payments')->sole()->id, 'succeeded');
        $this->assertInstanceOf(ShouldBeEncrypted::class, $job);
        $this->assertSame(3, $job->tries);
        $this->assertSame([2, 10], $job->backoff);
        $this->assertSame('database-uuids', config('queue.failed.driver'));
        DB::statement("CREATE TRIGGER reject_test BEFORE INSERT ON payouts BEGIN SELECT RAISE(ABORT, 'fixture'); END");
        try {
            $job->handle(app(Payments::class));
            $this->fail('Expected a retryable failure.');
        } catch (\RuntimeException $e) {
            $this->assertSame('Payment notice application failed.', $e->getMessage());
            $this->assertNull($e->getPrevious());
        }
        $this->assertDatabaseCount('payouts', 0);
        DB::statement('DROP TRIGGER reject_test');
        $job->handle(app(Payments::class));
        $job->handle(app(Payments::class));
        $this->assertDatabaseCount('payouts', 1);
        $this->assertDatabaseCount('loyalty_order_credits', 1);
    }

    public function test_session_throttle_has_retry_after(): void
    {
        Sanctum::actingAs($this->buyer);
        foreach (range(1, 20) as $i) {
            $this->open()->assertOk();
        }
        $this->open()->assertStatus(429)->assertHeader('Retry-After');
        $this->assertDatabaseCount('payments', 1);
    }
}
