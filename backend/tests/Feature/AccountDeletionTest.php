<?php

namespace Tests\Feature;

use App\Enums\OrderStatus;
use App\Enums\UserRole;
use App\Models\OtpCode;
use App\Models\User;
use App\Services\Orders\CreateOrder;
use App\Services\Payments\Payments;
use App\Services\Restaurants\CreateReview;
use App\Services\Sms\SmsSender;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;
use PHPUnit\Framework\Attributes\DataProvider;
use Symfony\Component\HttpKernel\Exception\HttpExceptionInterface;
use Tests\Support\RestaurantFixtures;
use Tests\TestCase;

final class AccountDeletionTest extends TestCase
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

    private function bearer(#[\SensitiveParameter] string $token): static
    {
        $this->app['auth']->forgetGuards();
        $this->flushHeaders();

        return $this->withToken($token);
    }

    public function test_delete_me_requires_bearer_and_only_revokes_and_anonymizes_the_current_customer(): void
    {
        $this->deleteJson('/api/v1/me')->assertUnauthorized();
        $user = User::factory()->create();
        $other = User::factory()->create();
        $first = $user->createToken('one')->plainTextToken;
        $second = $user->createToken('two')->plainTextToken;
        $foreign = $other->createToken('other')->plainTextToken;
        DB::table('sessions')->insert(['id' => 'test', 'user_id' => $user->id, 'payload' => 'private', 'last_activity' => 1]);
        DB::table('password_reset_tokens')->insert(['email' => $user->email, 'token' => 'old']);
        foreach ([$user, $other] as $profile) {
            OtpCode::query()->create(['phone' => $profile->phone, 'code_hash' => Hash::make('654321'), 'expires_at' => now()->addMinutes(5), 'attempts' => 0]);
        }
        $this->bearer($first)->deleteJson('/api/v1/me', ['user_id' => $other->id])->assertNoContent();
        $deleted = $user->fresh();
        foreach (['name', 'phone', 'email', 'email_verified_at', 'password', 'remember_token'] as $field) {
            $this->assertNull($deleted->$field);
        }
        $this->assertDatabaseCount('sessions', 0);
        $this->assertDatabaseCount('password_reset_tokens', 0);
        $this->assertSame($other->phone, OtpCode::query()->sole()->phone);
        foreach ([$first, $second] as $old) {
            $this->bearer($old)->getJson('/api/v1/me')->assertUnauthorized();
            $this->bearer($old)->deleteJson('/api/v1/me')->assertUnauthorized();
        }
        $this->bearer($foreign)->getJson('/api/v1/me')->assertOk()->assertJsonPath('data.id', $other->id);
        $this->assertSame($other->phone, $other->fresh()->phone);

        $this->app->instance(SmsSender::class, new class implements SmsSender
        {
            public function send(#[\SensitiveParameter] string $phone, #[\SensitiveParameter] string $code): void {}
        });
        $this->flushHeaders();
        $fields = ['phone' => $user->phone, 'code' => '654321'];
        $this->postJson('/api/v1/auth/otp/verify', $fields)->assertUnprocessable();
        OtpCode::query()->create(['phone' => $user->phone, 'code_hash' => Hash::make('654321'), 'expires_at' => now()->addMinutes(5), 'attempts' => 0]);
        $new = $this->postJson('/api/v1/auth/otp/verify', $fields)->assertOk()->assertJsonPath('user.name', null);
        $this->assertNotSame($user->id, $new->json('user.id'));
        $this->bearer($new->json('token'))->getJson('/api/v1/orders')->assertOk()->assertJsonPath('data', []);
        $this->bearer($first)->getJson('/api/v1/me')->assertUnauthorized();
    }

    public function test_pending_or_in_service_orders_block_erasure_then_served_financials_and_rating_survive_without_notes(): void
    {
        config(['payments.provider' => 'fake']);
        $buyer = User::factory()->create();
        $token = $buyer->createToken('customer')->plainTextToken;
        $venue = $this->restaurantFixture();
        $item = $this->itemFixture($this->categoryFixture($venue), ['price_minor' => 3333]);
        $input = ['table_id' => $this->tableFixture($venue)->id, 'items' => [['menu_item_id' => $item->id, 'quantity' => 1, 'note' => 'private']]];
        $order = app(CreateOrder::class)->execute($buyer, $input, 'az');
        $payments = app(Payments::class);
        $payment = $payments->open($buyer, (string) $order->id, (string) Str::uuid(), 'google_pay');
        $this->bearer($token)->deleteJson('/api/v1/me')->assertConflict();
        $payments->apply($payment->id, 'succeeded');
        $this->bearer($token)->deleteJson('/api/v1/me')->assertConflict();
        $this->assertSame('private', DB::table('order_items')->sole()->note);
        $this->assertNotNull($buyer->fresh()->phone);
        $order->refresh()->forceFill(['status' => OrderStatus::Served, 'note' => 'private'])->save();
        app(CreateReview::class)->execute($buyer, (string) $venue->id, ['order_id' => $order->id, 'rating' => 5, 'text' => 'private']);
        $this->bearer($token)->deleteJson('/api/v1/me')->assertNoContent();
        $this->assertDatabaseHas('orders', ['id' => $order->id, 'status' => 'served', 'total_minor' => 3333, 'note' => null]);
        $this->assertDatabaseHas('order_items', ['order_id' => $order->id, 'note' => null]);
        $this->assertDatabaseHas('payments', ['id' => $payment->id, 'status' => 'succeeded', 'amount_minor' => 3333]);
        $this->assertDatabaseHas('payouts', ['gross_minor' => 3333, 'commission_minor' => 166, 'restaurant_minor' => 3167]);
        $this->assertDatabaseHas('reviews', ['user_id' => $buyer->id, 'rating' => 5, 'text' => null]);
        $this->assertDatabaseCount('loyalty_order_credits', 1);
        try {
            app(CreateOrder::class)->execute($buyer, $input, 'az');
            $this->fail('A stale request cannot reintroduce notes');
        } catch (HttpExceptionInterface $e) {
            $this->assertSame(401, $e->getStatusCode());
        }
        $this->assertDatabaseCount('orders', 1);
    }

    #[DataProvider('privileged')]
    public function test_privileged_roles_are_protected_and_requests_are_limited(UserRole $role): void
    {
        $user = User::factory()->create(['role' => $role]);
        $token = $user->createToken('staff')->plainTextToken;
        for ($i = 0; $i < 3; $i++) {
            $this->bearer($token)->deleteJson('/api/v1/me')->assertForbidden();
        }
        $this->bearer($token)->deleteJson('/api/v1/me')->assertTooManyRequests();
        $this->assertSame($user->phone, $user->fresh()->phone);
        $this->bearer($token)->getJson('/api/v1/me')->assertOk();
    }

    public static function privileged(): array
    {
        return [[UserRole::Admin], [UserRole::Staff]];
    }

    public function test_root_drafts_are_stateless_trilingual_html_and_not_api_endpoints(): void
    {
        foreach (['privacy' => 'Deleting your account.', 'terms' => 'Terms of use'] as $path => $text) {
            $response = $this->get('/'.$path)->assertOk()->assertSeeText($text)->assertSeeText('Legal review pending.');
            foreach (['az', 'en', 'ru'] as $lang) {
                $response->assertSee('id="'.$lang.'"', false);
            }
            $this->assertEmpty($response->headers->getCookies());
            $this->getJson('/api/v1/'.$path)->assertNotFound();
        }
    }
}
