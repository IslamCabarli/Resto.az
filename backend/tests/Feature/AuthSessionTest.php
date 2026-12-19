<?php

namespace Tests\Feature;

use App\Enums\UserRole;
use App\Models\OtpCode;
use App\Models\Restaurant;
use App\Models\User;
use App\Policies\UserPolicy;
use App\Services\Sms\SmsSender;
use Database\Seeders\AuthDemoSeeder;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Database\Events\QueryExecuted;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Gate;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Route;
use Illuminate\Support\Facades\Schema;
use Laravel\Sanctum\PersonalAccessToken;
use LogicException;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class AuthSessionTest extends TestCase
{
    use RefreshDatabase;

    private const PHONE = '+994501234567';

    protected function setUp(): void
    {
        parent::setUp();
        $this->assertSame('sqlite', DB::connection()->getDriverName());
        $this->assertSame(':memory:', config('database.connections.sqlite.database'));
        $this->assertSame('array', config('cache.default'));
        $this->app->instance(SmsSender::class, new class implements SmsSender
        {
            public function send(#[\SensitiveParameter] string $phone, #[\SensitiveParameter] string $code): void {}
        });
    }

    public function test_real_otp_token_authenticates_me_with_exact_wrapped_contract_and_survives_another_request(): void
    {
        $token = $this->login();
        $user = User::query()->sole();
        $expected = ['data' => [
            'id' => $user->id, 'phone' => self::PHONE, 'name' => null,
            'locale' => 'az', 'role' => 'guest', 'restaurant_id' => null,
        ]];
        $this->bearer($token)->getJson('/api/v1/me')->assertOk()->assertExactJson($expected)
            ->assertHeader('Cache-Control', 'no-store, private');
        $this->bearer($token)->getJson('/api/v1/me')->assertOk()->assertExactJson($expected);
    }

    #[DataProvider('storedRoles')]
    public function test_existing_admin_and_staff_roles_are_derived_only_from_the_database(UserRole $role, ?int $restaurantId): void
    {
        // T05 adds the real restaurant FK; retain the role-tampering assertion.
        if ($restaurantId !== null) {
            Restaurant::factory()->create(['id' => $restaurantId]);
        }
        $user = User::factory()->create(['phone' => self::PHONE, 'role' => $role, 'restaurant_id' => $restaurantId, 'locale' => 'ru']);
        $this->challenge();
        $response = $this->postJson('/api/v1/auth/otp/verify', [
            'phone' => self::PHONE, 'code' => '654321', 'role' => 'guest', 'restaurant_id' => 999, 'locale' => 'en', 'id' => 999,
        ]);
        $response->assertOk()->assertJsonPath('user.role', $role->value)->assertJsonPath('user.restaurant_id', $restaurantId)
            ->assertJsonPath('user.locale', 'ru')->assertJsonPath('user.id', $user->id);
        $this->assertDatabaseCount('users', 1);
        $this->assertSame($role, $user->fresh()->role);
    }

    public static function storedRoles(): array
    {
        return ['admin' => [UserRole::Admin, null], 'staff' => [UserRole::Staff, 42]];
    }

    public function test_new_user_cannot_choose_id_role_restaurant_or_credentials_through_auth_payloads(): void
    {
        $this->postJson('/api/v1/auth/otp/request', [
            'phone' => self::PHONE, 'id' => 999, 'role' => 'admin', 'restaurant_id' => 42,
            'email' => 'synthetic@example.test', 'password' => 'synthetic-secret',
        ])->assertNoContent();
        OtpCode::query()->sole()->update(['code_hash' => Hash::make('654321')]);
        $this->postJson('/api/v1/auth/otp/verify', [
            'phone' => self::PHONE, 'code' => '654321', 'id' => 999, 'role' => 'admin', 'restaurant_id' => 42,
            'email' => 'synthetic@example.test', 'password' => 'synthetic-secret', 'locale' => 'ru', 'name' => 'Injected name',
        ])->assertOk()->assertJsonPath('user.role', 'guest')->assertJsonPath('user.restaurant_id', null)
            ->assertJsonPath('user.locale', 'az')->assertJsonPath('user.name', null);
        $user = User::query()->sole();
        $this->assertNotSame(999, $user->id);
        $this->assertNull($user->email);
        $this->assertNull($user->password);
    }

    public function test_patch_updates_only_the_authenticated_users_name_and_locale_and_ignores_get_target_ids(): void
    {
        $user = User::factory()->create(['phone' => self::PHONE]);
        $other = User::factory()->create(['name' => 'Other user', 'locale' => 'ru']);
        $token = $this->login();
        $this->bearer($token)->patchJson('/api/v1/me', ['name' => 'Updated name', 'locale' => 'en'])
            ->assertOk()->assertJsonPath('data.id', $user->id)->assertJsonPath('data.name', 'Updated name')->assertJsonPath('data.locale', 'en');
        $this->assertSame('Updated name', $user->fresh()->name);
        $this->assertSame('en', $user->fresh()->locale);
        $this->assertSame('Other user', $other->fresh()->name);
        $this->assertSame('ru', $other->fresh()->locale);
        $this->bearer($token)->getJson('/api/v1/me?user_id='.$other->id.'&id='.$other->id)->assertOk()->assertJsonPath('data.id', $user->id);
        $this->bearer($token)->getJson('/api/v1/users/'.$other->id)->assertNotFound();
    }

    public function test_name_only_locale_only_and_empty_patch_preserve_other_profile_fields(): void
    {
        $token = $this->login();
        $this->bearer($token)->patchJson('/api/v1/me', ['name' => 'Only name'])->assertOk()->assertJsonPath('data.locale', 'az');
        $this->bearer($token)->patchJson('/api/v1/me', ['locale' => 'ru'])->assertOk()->assertJsonPath('data.name', 'Only name');
        $this->bearer($token)->patchJson('/api/v1/me', [])->assertOk()->assertJsonPath('data.locale', 'ru');
    }

    #[DataProvider('forbiddenProfileFields')]
    public function test_patch_rejects_unknown_ownership_role_and_credential_mutations_including_null_values(string $field, mixed $value): void
    {
        $user = User::factory()->create(['phone' => self::PHONE, 'name' => 'Original']);
        $before = $user->fresh()->getAttributes();
        $token = $this->login();
        $response = $this->bearer($token)->patchJson('/api/v1/me', ['name' => 'Must not persist', $field => $value]);
        $response->assertUnprocessable()->assertJsonValidationErrors('fields')->assertJsonPath('code', 'validation_failed');
        $this->assertStringNotContainsString('validation.', $response->getContent());
        $this->assertTrue($before === $user->fresh()->getAttributes(), 'Rejected input must not mutate any user attribute.');
    }

    public static function forbiddenProfileFields(): array
    {
        return [
            'role' => ['role', 'admin'], 'null role' => ['role', null], 'id' => ['id', 999],
            'user id' => ['user_id', 999], 'phone' => ['phone', '+994501234568'],
            'restaurant' => ['restaurant_id', 42], 'null restaurant' => ['restaurant_id', null],
            'email' => ['email', 'synthetic@example.test'], 'password' => ['password', 'synthetic-secret'],
            'remember token' => ['remember_token', 'synthetic-secret'], 'email verification' => ['email_verified_at', '2026-12-11'],
            'credential' => ['credentials', ['token' => 'synthetic-token']], 'arbitrary' => ['unknown', true],
        ];
    }

    #[DataProvider('invalidProfileValues')]
    public function test_patch_name_and_locale_are_nonnullable_strings_with_supported_values(string $field, mixed $value): void
    {
        $token = $this->login();
        $response = $this->bearer($token)->patchJson('/api/v1/me', [$field => $value]);
        $response->assertUnprocessable()->assertJsonValidationErrors($field);
        $this->assertStringNotContainsString('validation.', $response->getContent());
    }

    public static function invalidProfileValues(): array
    {
        return [
            'null name' => ['name', null], 'numeric name' => ['name', 4], 'array name' => ['name', []],
            'long name' => ['name', str_repeat('x', 256)], 'empty name' => ['name', ''],
            'null locale' => ['locale', null], 'bad locale' => ['locale', 'fr'], 'array locale' => ['locale', []],
        ];
    }

    #[DataProvider('profileErrorLocales')]
    public function test_forbidden_profile_fields_have_localized_custom_messages(string $locale, string $message): void
    {
        $token = $this->login();
        $this->bearer($token)->withHeader('Accept-Language', $locale)->patchJson('/api/v1/me', ['role' => 'admin'])
            ->assertUnprocessable()->assertJsonPath('errors.fields', [$message])->assertHeader('Content-Language', $locale);
    }

    public static function profileErrorLocales(): array
    {
        return [
            'az' => ['az', 'Yalnız ad və dil dəyişdirilə bilər.'],
            'en' => ['en', 'Only name and locale may be updated.'],
            'ru' => ['ru', 'Можно изменить только имя и язык.'],
        ];
    }

    public function test_user_policy_enforces_ownership_even_for_an_admin_and_both_me_endpoints_use_it(): void
    {
        $user = User::factory()->create(['phone' => self::PHONE, 'role' => UserRole::Admin]);
        $other = User::factory()->create();
        $this->assertInstanceOf(UserPolicy::class, Gate::getPolicyFor($user));
        foreach (['view', 'update'] as $ability) {
            $this->assertTrue(Gate::forUser($user)->allows($ability, $user));
            $this->assertFalse(Gate::forUser($user)->allows($ability, $other));
        }
        $token = $this->login();
        Gate::policy(User::class, DeniedAuthProfilePolicy::class);
        $this->bearer($token)->getJson('/api/v1/me')->assertForbidden()->assertJsonPath('code', 'forbidden');
        $this->bearer($token)->patchJson('/api/v1/me', ['name' => 'Forbidden'])->assertForbidden()->assertJsonPath('code', 'forbidden');
    }

    #[DataProvider('protectedEndpoints')]
    public function test_protected_endpoints_reject_missing_and_invalid_bearer_tokens(string $method, string $url): void
    {
        $this->{$method}($url)->assertUnauthorized()->assertJsonPath('code', 'unauthenticated');
        $this->bearer('synthetic-invalid-token')->{$method}($url)->assertUnauthorized()->assertJsonPath('code', 'unauthenticated');
    }

    #[DataProvider('oversizedBearerRequests')]
    public function test_out_of_range_bearer_ids_are_unauthenticated_without_token_lookup(string $method, string $url, string $token): void
    {
        $lookups = [];
        DB::listen(function (QueryExecuted $query) use (&$lookups): void {
            if (str_contains($query->sql, 'personal_access_tokens')) {
                $lookups[] = $query->sql;
            }
        });

        $response = $this->bearer($token)->{$method}($url);
        $response->assertUnauthorized()->assertJsonPath('code', 'unauthenticated');
        $this->assertInstanceOf(\stdClass::class, json_decode($response->getContent())->errors);
        $this->assertSame([], $lookups);
    }

    public static function oversizedBearerRequests(): array
    {
        $cases = [];
        foreach (self::protectedEndpoints() as $route => [$method, $url]) {
            foreach ([
                'signed bigint overflow' => '9223372036854775808',
                'very large integer' => str_repeat('9', 200),
                'zero-prefixed overflow' => '0009223372036854775808',
            ] as $label => $id) {
                $cases[$route.' '.$label] = [$method, $url, $id.'|x'];
            }
        }

        return $cases;
    }

    public function test_signed_bigint_maximum_and_leading_zero_ids_remain_valid(): void
    {
        $user = User::factory()->create(['phone' => self::PHONE]);
        $issued = $user->createToken('Boundary fixture');
        [$oldId, $secret] = explode('|', $issued->plainTextToken, 2);
        $maximum = '9223372036854775807';
        DB::table('personal_access_tokens')->where('id', $oldId)->update(['id' => $maximum]);

        foreach ([$maximum, '000'.$maximum] as $id) {
            $this->bearer($id.'|'.$secret)->getJson('/api/v1/me')
                ->assertOk()->assertJsonPath('data.id', $user->id);
        }
    }

    public function test_native_opaque_token_lookup_remains_supported(): void
    {
        $token = $this->login();
        [, $secret] = explode('|', $token, 2);
        $this->bearer($secret)->getJson('/api/v1/me')->assertOk();
    }

    public static function protectedEndpoints(): array
    {
        return ['get me' => ['getJson', '/api/v1/me'], 'patch me' => ['patchJson', '/api/v1/me'], 'logout' => ['postJson', '/api/v1/auth/logout']];
    }

    public function test_sanctum_is_bearer_only_and_does_not_accept_a_web_session(): void
    {
        $this->assertSame([], config('sanctum.guard'));
        $this->assertSame([], config('sanctum.stateful'));
        $this->assertFalse(config('sanctum.routes'));
        $this->assertNull(config('sanctum.expiration'));
        $this->actingAs(User::factory()->create(), 'web');
        $this->getJson('/api/v1/me')->assertUnauthorized();
        $this->postJson('/api/v1/auth/logout')->assertUnauthorized();
    }

    public function test_optional_spa_csrf_route_is_not_registered_and_existing_operational_routes_remain(): void
    {
        $this->assertFalse(Route::has('sanctum.csrf-cookie'));
        $this->get('/sanctum/csrf-cookie')->assertNotFound();
        $this->get('/')->assertOk();
        $this->get('/up')->assertOk();
        $this->getJson('/api/v1/health')->assertOk()->assertExactJson(['status' => 'ok']);
        $this->getJson('/api/v1/restaurants')->assertOk()->assertExactJson([
            'data' => [], 'meta' => ['page' => 1, 'per_page' => 20, 'total' => 0],
        ]);
        $this->getJson('/api/v1/no-such-route')->assertNotFound();
    }

    public function test_logout_revokes_only_the_current_bearer_and_keeps_other_device_and_other_user_tokens(): void
    {
        $currentToken = $this->login();
        $user = User::query()->sole();
        $otherDevice = $user->createToken('Other device');
        $otherUser = User::factory()->create();
        $otherUserToken = $otherUser->createToken('Other user device');
        $currentId = PersonalAccessToken::findToken($currentToken)->id;
        $this->bearer($currentToken)->postJson('/api/v1/auth/logout', [
            'token_id' => $otherDevice->accessToken->id, 'user_id' => $otherUser->id,
        ])->assertNoContent();
        $this->assertDatabaseMissing('personal_access_tokens', ['id' => $currentId]);
        $this->assertDatabaseHas('personal_access_tokens', ['id' => $otherDevice->accessToken->id]);
        $this->assertDatabaseHas('personal_access_tokens', ['id' => $otherUserToken->accessToken->id]);
        $this->assertDatabaseCount('personal_access_tokens', 2);
        $this->bearer($currentToken)->getJson('/api/v1/me')->assertUnauthorized();
        $this->bearer($currentToken)->postJson('/api/v1/auth/logout')->assertUnauthorized();
        $this->bearer($otherDevice->plainTextToken)->getJson('/api/v1/me')->assertOk()->assertJsonPath('data.id', $user->id);
        $this->bearer($otherUserToken->plainTextToken)->getJson('/api/v1/me')->assertOk()->assertJsonPath('data.id', $otherUser->id);
    }

    public function test_successful_and_rejected_auth_profile_and_logout_requests_do_not_log_sensitive_data_even_with_debug_true(): void
    {
        config(['app.debug' => true]);
        Log::spy();
        $token = $this->login();
        $this->bearer($token)->getJson('/api/v1/me')->assertOk();
        $response = $this->bearer($token)->patchJson('/api/v1/me', ['password' => 'synthetic-secret']);
        $response->assertUnprocessable();
        $this->assertStringNotContainsString('synthetic-secret', $response->getContent());
        $this->assertStringNotContainsString($token, $response->getContent());
        $this->assertStringNotContainsString(self::PHONE, $response->getContent());
        $this->bearer($token)->postJson('/api/v1/auth/logout')->assertNoContent();
        foreach (['info', 'debug', 'error', 'warning', 'notice', 'critical', 'alert', 'emergency', 'log'] as $method) {
            Log::shouldNotHaveReceived($method);
        }
    }

    public function test_additive_user_migration_preserves_legacy_data_indexes_hidden_hashed_password_and_nullable_phone(): void
    {
        // Reverse only the dependent T05 schema inside this isolated SQLite test,
        // so every original T03-only schema/legacy-data assertion remains intact.
        $catalogMigrations = array_map(fn (string $file) => require database_path('migrations/'.$file), [
            '2026_12_12_000001_create_restaurant_catalog_tables.php',
            '2026_12_12_000002_create_restaurant_menu_tables.php',
            '2026_12_12_000003_create_restaurant_tables_and_staff.php',
            '2026_12_12_000004_add_restaurant_foreign_key_to_users_table.php',
            '2026_12_19_000001_index_location_and_maintain_restaurant_budgets.php',
            '2026_12_19_000002_create_restaurant_reviews_table.php',
            '2026_12_19_000003_create_customer_orders.php',
            '2026_12_19_000004_create_loyalty_progress.php',
            '2026_12_19_000005_create_sandbox_payments.php',
        ]);
        foreach (array_reverse($catalogMigrations) as $dependent) {
            $dependent->down();
        }
        $migration = require database_path('migrations/2026_12_11_000001_add_phone_auth_to_users_table.php');
        $migration->down();
        $hash = Hash::make('synthetic-legacy-secret');
        $id = DB::table('users')->insertGetId([
            'name' => 'Legacy user', 'email' => 'legacy@example.test', 'password' => $hash,
            'email_verified_at' => now(), 'created_at' => now(), 'updated_at' => now(),
        ]);
        $migration->up();
        $user = User::query()->findOrFail($id);
        $this->assertSame('Legacy user', $user->name);
        $this->assertSame('legacy@example.test', $user->email);
        $this->assertSame($hash, $user->password);
        $this->assertNull($user->phone);
        $this->assertSame('az', $user->locale);
        $this->assertSame(UserRole::Guest, $user->role);
        $this->assertNull($user->restaurant_id);
        $this->assertArrayNotHasKey('password', $user->toArray());
        $this->assertArrayNotHasKey('remember_token', $user->toArray());
        $this->assertTrue(Schema::hasIndex('users', ['email'], 'unique'));
        $this->assertTrue(Schema::hasIndex('users', ['phone'], 'unique'));
        $this->assertTrue(Schema::hasIndex('users', ['restaurant_id']));
        $this->assertFalse(Schema::hasTable('restaurants'));
        $this->assertSame([], Schema::getForeignKeys('users'));
        $native = User::query()->create(['phone' => '+994501234568'])->refresh();
        $this->assertNull($native->name);
        $this->assertNull($native->email);
        $this->assertNull($native->password);
        foreach ($catalogMigrations as $dependent) {
            $dependent->up();
        }
    }

    public function test_factory_produces_unique_valid_phones_and_compatible_legacy_fields(): void
    {
        $users = User::factory()->count(3)->create();
        $this->assertCount(3, $users->pluck('phone')->unique());
        foreach ($users as $user) {
            $this->assertMatchesRegularExpression('/\A\+994[1-9][0-9]{8}\z/', $user->phone);
            $this->assertSame(UserRole::Guest, $user->role);
            $this->assertSame('az', $user->locale);
            $this->assertNotNull($user->email);
            $this->assertTrue(Hash::check('password', $user->password));
        }
    }

    public function test_local_demo_seeder_is_idempotent_and_database_seeder_does_not_insert_test_user(): void
    {
        $this->app['env'] = 'local';
        Log::spy();
        $seeder = new DatabaseSeeder;
        $seeder->setContainer($this->app);
        $seeder->run();
        $seeder->run();
        // T05 intentionally adds five staff, never an unconditional Test User.
        $this->assertDatabaseCount('users', 6);
        $this->assertSame(5, User::query()->where('role', UserRole::Staff->value)->count());
        $user = User::query()->where('role', UserRole::Admin->value)->sole();
        $this->assertSame('+994500000001', $user->phone);
        $this->assertSame('Demo admin', $user->name);
        $this->assertSame('az', $user->locale);
        $this->assertSame(UserRole::Admin, $user->role);
        $this->assertNull($user->restaurant_id);
        $this->assertNull($user->email);
        $this->assertNull($user->password);
        $this->assertDatabaseCount('otp_codes', 0);
        $this->assertDatabaseCount('personal_access_tokens', 0);
        Log::shouldNotHaveReceived('info');
        Log::shouldNotHaveReceived('log');
    }

    public function test_local_demo_seeder_does_not_promote_an_existing_row_or_other_seeded_users(): void
    {
        $existing = User::factory()->create(['phone' => '+994500000001', 'name' => 'Existing guest']);
        $unrelated = User::factory()->create(['role' => UserRole::Guest]);
        $this->app['env'] = 'local';
        (new AuthDemoSeeder)->run();
        $this->assertSame(UserRole::Guest, $existing->fresh()->role);
        $this->assertSame('Existing guest', $existing->fresh()->name);
        $this->assertSame(UserRole::Guest, $unrelated->fresh()->role);
        $this->assertDatabaseCount('users', 2);
    }

    #[DataProvider('nonlocalSeederEnvironments')]
    public function test_auth_demo_seeder_refuses_every_nonlocal_environment_without_writes(string $environment): void
    {
        $this->app['env'] = $environment;
        try {
            (new AuthDemoSeeder)->run();
            $this->fail('Expected local-only seeder guard.');
        } catch (LogicException $exception) {
            $this->assertSame('Auth demo seeding is local-only.', $exception->getMessage());
        }
        $this->assertDatabaseCount('users', 0);
    }

    public static function nonlocalSeederEnvironments(): array
    {
        return ['testing' => ['testing'], 'staging' => ['staging'], 'production' => ['production']];
    }

    private function challenge(): void
    {
        OtpCode::query()->create([
            'phone' => self::PHONE, 'code_hash' => Hash::make('654321'), 'expires_at' => now()->addMinutes(5), 'attempts' => 0,
        ]);
    }

    private function login(): string
    {
        $this->challenge();
        $response = $this->postJson('/api/v1/auth/otp/verify', ['phone' => self::PHONE, 'code' => '654321']);
        $response->assertOk();

        return $response->json('token');
    }

    private function bearer(#[\SensitiveParameter] string $token): static
    {
        // Separate HTTP requests in PHPUnit must not reuse RequestGuard's in-process user cache.
        $this->app['auth']->forgetGuards();
        $this->flushHeaders();

        return $this->withHeader('Authorization', 'Bearer '.$token);
    }
}

final class DeniedAuthProfilePolicy
{
    public function view(User $user, User $profile): bool
    {
        return false;
    }

    public function update(User $user, User $profile): bool
    {
        return false;
    }
}
