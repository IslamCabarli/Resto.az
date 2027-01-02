<?php

namespace Tests\Feature;

use App\Models\OtpCode;
use App\Models\User;
use App\Services\Auth\OtpRateLimiter;
use App\Services\Sms\SmsSender;
use Illuminate\Cache\ArrayStore;
use Illuminate\Cache\Repository;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Events\QueryExecuted;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Log;
use Illuminate\Testing\TestResponse;
use Laravel\Sanctum\PersonalAccessToken;
use PHPUnit\Framework\Attributes\DataProvider;
use RuntimeException;
use Symfony\Component\HttpKernel\Exception\ServiceUnavailableHttpException;
use Tests\TestCase;

class AuthOtpTest extends TestCase
{
    use RefreshDatabase;

    private const PHONE = '+994501234567';

    private OtpTestSmsSender $sms;

    protected function setUp(): void
    {
        // RefreshDatabase must run in testing: never weaken the existing PostGIS guard.
        parent::setUp();
        $this->assertSame('sqlite', DB::connection()->getDriverName());
        $this->assertSame(':memory:', config('database.connections.sqlite.database'));
        $this->assertSame('array', config('cache.default'));
        $this->sms = new OtpTestSmsSender;
        $this->app->instance(SmsSender::class, $this->sms);
    }

    public function test_request_is_empty_204_hashes_a_six_digit_code_and_does_not_create_a_user(): void
    {
        $this->freezeSecond();
        $this->requestOtp()->assertNoContent()->assertHeader('Cache-Control', 'no-store, private');

        $challenge = OtpCode::query()->sole();
        $code = $this->sms->latestCode();
        $this->assertMatchesRegularExpression('/\A[0-9]{6}\z/', $code);
        $this->assertNotSame('123456', $code);
        $this->assertTrue(Hash::check($code, $challenge->code_hash));
        $this->assertNotSame($code, $challenge->code_hash);
        $this->assertSame(300, (int) now()->diffInSeconds($challenge->expires_at));
        $this->assertSame(0, $challenge->attempts);
        $this->assertNull($challenge->consumed_at);
        $this->assertArrayNotHasKey('code_hash', $challenge->toArray());
        $this->assertArrayNotHasKey('phone', $challenge->toArray());
        $this->assertDatabaseCount('users', 0);
        $this->assertDatabaseCount('personal_access_tokens', 0);
        $this->assertSame([
            'id', 'phone', 'code_hash', 'expires_at', 'attempts', 'consumed_at', 'created_at', 'updated_at',
        ], array_keys($challenge->getAttributes()));
    }

    public function test_verify_returns_flat_token_and_exact_complete_new_guest_contract_with_native_token_hash(): void
    {
        $this->requestOtp()->assertNoContent();
        $response = $this->verifyOtp($this->sms->latestCode(), ['device_name' => 'Test device']);
        $response->assertOk()->assertHeader('Cache-Control', 'no-store, private');
        $this->assertSame(['token', 'user'], array_keys($response->json()));
        $user = User::query()->sole();
        $this->assertSame([
            'id' => $user->id,
            'phone' => self::PHONE,
            'name' => null,
            'locale' => 'az',
            'role' => 'guest',
            'restaurant_id' => null,
        ], $response->json('user'));
        $this->assertNull($user->email);
        $this->assertNull($user->password);
        $token = PersonalAccessToken::query()->sole();
        $plainToken = $response->json('token');
        $this->assertIsString($plainToken);
        $this->assertSame(hash('sha256', explode('|', $plainToken, 2)[1]), $token->token);
        $this->assertNotSame($plainToken, $token->token);
        $this->assertSame('Test device', $token->name);
        $this->assertNull($token->expires_at);
        $this->assertTrue($token->tokenable->is($user));
        $this->assertSame(1, OtpCode::query()->sole()->attempts);
        $this->assertNotNull(OtpCode::query()->sole()->consumed_at);
    }

    public function test_wrong_attempts_are_committed_and_five_wrong_checks_prevent_even_a_correct_sixth_check(): void
    {
        $this->requestOtp()->assertNoContent();
        $code = $this->sms->latestCode();
        for ($attempt = 1; $attempt <= 5; $attempt++) {
            $this->assertInvalidOtp($this->verifyOtp($this->differentCode($code)));
            $this->assertSame($attempt, OtpCode::query()->sole()->attempts);
        }
        $this->assertInvalidOtp($this->verifyOtp($code));
        $this->assertSame(5, OtpCode::query()->sole()->attempts);
        $this->assertDatabaseCount('users', 0);
        $this->assertDatabaseCount('personal_access_tokens', 0);
    }

    public function test_fifth_check_can_succeed_after_four_committed_wrong_attempts(): void
    {
        $this->requestOtp()->assertNoContent();
        $code = $this->sms->latestCode();
        for ($attempt = 0; $attempt < 4; $attempt++) {
            $this->assertInvalidOtp($this->verifyOtp($this->differentCode($code)));
        }
        $this->verifyOtp($code)->assertOk();
        $this->assertSame(5, OtpCode::query()->sole()->attempts);
        $this->assertDatabaseCount('personal_access_tokens', 1);
    }

    #[DataProvider('expiryOffsets')]
    public function test_expiry_at_or_after_the_exact_boundary_rejects_without_issuing_a_token(int $offset): void
    {
        $this->freezeSecond();
        $this->requestOtp()->assertNoContent();
        $this->travel(300 + $offset)->seconds();
        $this->assertInvalidOtp($this->verifyOtp($this->sms->latestCode()));
        $this->assertSame(0, OtpCode::query()->sole()->attempts);
        $this->assertDatabaseCount('users', 0);
        $this->assertDatabaseCount('personal_access_tokens', 0);
    }

    public static function expiryOffsets(): array
    {
        return ['exact boundary' => [0], 'expired' => [1]];
    }

    public function test_a_consumed_challenge_cannot_be_replayed_and_issues_only_one_token(): void
    {
        $this->requestOtp()->assertNoContent();
        $code = $this->sms->latestCode();
        $this->verifyOtp($code)->assertOk();
        $this->assertInvalidOtp($this->verifyOtp($code));
        $this->assertDatabaseCount('users', 1);
        $this->assertDatabaseCount('personal_access_tokens', 1);
        $this->assertSame(1, OtpCode::query()->sole()->attempts);
    }

    public function test_resend_consumes_old_pending_challenges_and_resets_attempts_on_the_latest_only(): void
    {
        $this->requestOtp()->assertNoContent();
        $old = OtpCode::query()->sole();
        $old->update(['attempts' => 4]);
        $this->requestOtp()->assertNoContent();
        $latest = OtpCode::query()->latest('id')->firstOrFail();
        $this->assertNotNull($old->fresh()->consumed_at);
        $this->assertNull($latest->consumed_at);
        $this->assertSame(0, $latest->attempts);
        $this->assertNotSame($old->id, $latest->id);
        $oldCode = $this->differentCode($this->sms->latestCode());
        $old->update(['code_hash' => Hash::make($oldCode)]);
        $this->assertInvalidOtp($this->verifyOtp($oldCode));
        $this->verifyOtp($this->sms->latestCode())->assertOk();
        $this->assertSame(4, $old->fresh()->attempts);
        $this->assertDatabaseCount('personal_access_tokens', 1);
    }

    public function test_older_unconsumed_row_is_never_a_fallback_for_a_newer_consumed_row(): void
    {
        $this->challenge('654321');
        $this->challenge('987654', ['consumed_at' => now()]);
        $this->assertInvalidOtp($this->verifyOtp('654321'));
        $this->assertDatabaseCount('personal_access_tokens', 0);
    }

    public function test_user_existence_is_not_revealed_or_queried_before_valid_verification(): void
    {
        User::factory()->create(['phone' => self::PHONE]);
        $userReads = [];
        DB::listen(function (QueryExecuted $query) use (&$userReads): void {
            if (str_starts_with(strtolower($query->sql), 'select') && str_contains($query->sql, '"users"')) {
                $userReads[] = $query->sql;
            }
        });
        $existing = $this->requestOtp();
        $missing = $this->requestOtp('+994501234568');
        $existing->assertNoContent();
        $missing->assertNoContent();
        $this->assertSame($existing->getContent(), $missing->getContent());
        $wrongExisting = $this->verifyOtp('123456');
        $wrongMissing = $this->verifyOtp('123456', [], '+994501234568');
        $this->assertInvalidOtp($wrongExisting);
        $this->assertInvalidOtp($wrongMissing);
        $this->assertSame($wrongExisting->json(), $wrongMissing->json());
        $this->assertSame([], $userReads);
        $this->assertDatabaseCount('users', 1);
    }

    public function test_missing_challenge_has_the_same_native_field_error_as_wrong_code(): void
    {
        $missing = $this->verifyOtp('654321');
        $this->assertInvalidOtp($missing);
        $this->requestOtp()->assertNoContent();
        $wrong = $this->verifyOtp($this->differentCode($this->sms->latestCode()));
        $this->assertSame($missing->json(), $wrong->json());
    }

    #[DataProvider('invalidPhones')]
    public function test_phone_input_is_strict_azerbaijani_e164_on_both_public_endpoints(mixed $phone): void
    {
        $this->postJson('/api/v1/auth/otp/request', ['phone' => $phone])->assertUnprocessable()->assertJsonValidationErrors('phone');
        $this->postJson('/api/v1/auth/otp/verify', ['phone' => $phone, 'code' => '654321'])->assertUnprocessable()->assertJsonValidationErrors('phone');
        $this->assertDatabaseCount('otp_codes', 0);
        $this->assertSame([], $this->sms->messages);
    }

    public static function invalidPhones(): array
    {
        return [
            'null' => [null], 'empty' => [''], 'numeric' => [994501234567],
            'array' => [['+994501234567']], 'missing plus' => ['994501234567'],
            'wrong country' => ['+995501234567'], 'zero first digit' => ['+994001234567'],
            'short' => ['+99450123456'], 'long' => ['+9945012345678'],
            'unicode' => ['+994５０１２３４５６７'], 'whitespace' => [' +994501234567 '],
            'trailing newline' => ["+994501234567\n"],
        ];
    }

    #[DataProvider('invalidCodes')]
    public function test_code_is_exactly_six_ascii_digits_and_a_string(mixed $code): void
    {
        $this->postJson('/api/v1/auth/otp/verify', ['phone' => self::PHONE, 'code' => $code])
            ->assertUnprocessable()->assertJsonValidationErrors('code');
        $this->assertDatabaseCount('users', 0);
    }

    public static function invalidCodes(): array
    {
        return [
            'null' => [null], 'integer' => [654321], 'array' => [['654321']],
            'short' => ['54321'], 'long' => ['7654321'], 'letters' => ['65432a'],
            'unicode' => ['６５４３２１'], 'whitespace' => [' 654321 '], 'newline' => ["654321\n"],
        ];
    }

    #[DataProvider('invalidDeviceNames')]
    public function test_device_name_is_optional_but_when_present_must_be_a_bounded_string(mixed $name): void
    {
        $this->postJson('/api/v1/auth/otp/verify', ['phone' => self::PHONE, 'code' => '654321', 'device_name' => $name])
            ->assertUnprocessable()->assertJsonValidationErrors('device_name');
    }

    public static function invalidDeviceNames(): array
    {
        return ['null' => [null], 'array' => [[]], 'numeric' => [12], 'too long' => [str_repeat('x', 256)]];
    }

    public function test_missing_required_fields_are_native_localized_validation_errors(): void
    {
        $this->postJson('/api/v1/auth/otp/request')->assertUnprocessable()->assertJsonValidationErrors('phone');
        $this->postJson('/api/v1/auth/otp/verify')->assertUnprocessable()->assertJsonValidationErrors(['phone', 'code']);
    }

    public function test_leading_zero_code_and_max_length_device_name_are_valid_strings(): void
    {
        $this->challenge('012345');
        $this->verifyOtp('012345', ['device_name' => str_repeat('x', 255)])->assertOk();
        $this->assertSame(255, strlen(PersonalAccessToken::query()->sole()->name));
    }

    public function test_phone_request_quota_applies_across_different_ips(): void
    {
        $this->freezeSecond();
        for ($i = 1; $i <= 3; $i++) {
            $this->requestOtp(self::PHONE, '192.0.2.'.$i)->assertNoContent();
        }
        $this->assertRateLimited($this->requestOtp(self::PHONE, '192.0.2.4'), 600);
        $this->assertDatabaseCount('otp_codes', 3);
        $this->assertCount(3, $this->sms->messages);
    }

    public function test_ip_request_quota_applies_across_different_phones(): void
    {
        $this->freezeSecond();
        for ($i = 1; $i <= 3; $i++) {
            $this->requestOtp('+99450123456'.$i)->assertNoContent();
        }
        $this->assertRateLimited($this->requestOtp('+994501234569'), 600);
        $this->assertDatabaseCount('otp_codes', 3);
    }

    public function test_combined_quota_resets_at_600_seconds_not_599(): void
    {
        $this->freezeSecond();
        for ($i = 0; $i < 3; $i++) {
            $this->requestOtp()->assertNoContent();
        }
        $this->assertRateLimited($this->requestOtp(), 600);
        $this->travel(599)->seconds();
        $this->assertRateLimited($this->requestOtp(), 1);
        $this->travel(1)->seconds();
        $this->requestOtp()->assertNoContent();
        $this->assertDatabaseCount('otp_codes', 4);
    }

    public function test_phone_rejection_does_not_charge_the_other_ip_quota(): void
    {
        for ($i = 1; $i <= 3; $i++) {
            $this->requestOtp(self::PHONE, '192.0.2.'.$i)->assertNoContent();
        }
        $this->requestOtp(self::PHONE, '192.0.2.9')->assertStatus(429);
        for ($i = 1; $i <= 3; $i++) {
            $this->requestOtp('+99450123456'.$i, '192.0.2.9')->assertNoContent();
        }
    }

    public function test_ip_rejection_does_not_charge_the_other_phone_quota(): void
    {
        for ($i = 1; $i <= 3; $i++) {
            $this->requestOtp('+99450123456'.$i)->assertNoContent();
        }
        $this->requestOtp(self::PHONE)->assertStatus(429);
        for ($i = 1; $i <= 3; $i++) {
            $this->requestOtp(self::PHONE, '192.0.2.'.$i)->assertNoContent();
        }
    }

    public function test_quota_keys_are_hmacs_and_both_locks_enclose_admission_in_deterministic_order(): void
    {
        $store = new OtpTracingArrayStore;
        Cache::extend('otp-tracing', fn () => new Repository($store));
        config(['cache.default' => 'otp-tracing', 'cache.stores.otp-tracing' => ['driver' => 'otp-tracing']]);
        $this->requestOtp()->assertNoContent();
        $expected = [$this->cacheKey('phone', self::PHONE).':admission', $this->cacheKey('ip', '192.0.2.10').':admission'];
        sort($expected, SORT_STRING);
        $this->assertSame($expected, array_slice($store->requestedLocks, 0, 2));
        $this->assertNotEmpty($store->quotaLockCounts);
        $this->assertSame([2], array_values(array_unique($store->quotaLockCounts)));
        foreach (array_keys($store->all()) as $key) {
            $this->assertMatchesRegularExpression('/\Aotp:(phone|ip):[a-f0-9]{64}(:timer)?\z/', $key);
            $this->assertStringNotContainsString(self::PHONE, $key);
            $this->assertStringNotContainsString('192.0.2.10', $key);
        }
        $this->assertSame([], $store->locks);
    }

    public function test_interleaved_admission_cannot_pass_the_distributed_quota_locks(): void
    {
        $store = new OtpTracingArrayStore;
        Cache::extend('otp-interleaved', fn () => new Repository($store));
        config(['cache.default' => 'otp-interleaved', 'cache.stores.otp-interleaved' => ['driver' => 'otp-interleaved']]);
        $blocked = false;
        $store->onFirstIncrement = function () use (&$blocked): void {
            try {
                $this->app->make(OtpRateLimiter::class)->admit(self::PHONE, '192.0.2.10');
            } catch (ServiceUnavailableHttpException) {
                $blocked = true;
            }
        };
        $this->requestOtp()->assertNoContent();
        $this->assertTrue($blocked);
        $this->assertSame(1, Cache::get($this->cacheKey('phone', self::PHONE)));
        $this->assertSame(1, Cache::get($this->cacheKey('ip', '192.0.2.10')));
        $this->assertSame([], $store->locks);
    }

    #[DataProvider('heldLocks')]
    public function test_lock_contention_fails_closed_without_creating_or_consuming_challenges(string $kind, bool $verify): void
    {
        $this->challenge('654321');
        $key = match ($kind) {
            'phone' => $this->cacheKey('phone', self::PHONE).':admission',
            'ip' => $this->cacheKey('ip', '192.0.2.10').':admission',
            default => $this->cacheKey('phone', self::PHONE).':challenge',
        };
        $lock = Cache::lock($key, 30);
        $this->assertTrue($lock->get());
        try {
            $response = $verify ? $this->verifyOtp('654321') : $this->requestOtp();
            $response->assertStatus(503)->assertJsonPath('code', 'service_unavailable');
            $this->assertSame(0, OtpCode::query()->sole()->attempts);
            $this->assertNull(OtpCode::query()->sole()->consumed_at);
            $this->assertDatabaseCount('personal_access_tokens', 0);
        } finally {
            $lock->release();
        }
    }

    public static function heldLocks(): array
    {
        return [
            'phone quota' => ['phone', false], 'ip quota' => ['ip', false],
            'request challenge' => ['challenge', false], 'verify challenge' => ['challenge', true],
        ];
    }

    public function test_verification_selects_the_latest_row_with_a_db_write_lock_inside_the_phone_lock_and_transaction(): void
    {
        $this->challenge('654321');
        $observations = [];
        OtpCode::addGlobalScope('otp-lock-test', function (Builder $builder) use (&$observations): void {
            $observations[] = [
                $builder->getQuery()->lock,
                DB::transactionLevel(),
                Cache::lock($this->cacheKey('phone', self::PHONE).':challenge')->isLocked(),
                $builder->getQuery()->orders,
            ];
        });
        try {
            $this->verifyOtp('654321')->assertOk();
        } finally {
            OtpCode::clearBootedModels();
        }
        $this->assertNotEmpty($observations);
        $this->assertTrue($observations[0][0]);
        $this->assertGreaterThanOrEqual(2, $observations[0][1]);
        $this->assertTrue($observations[0][2]);
        $this->assertSame([['column' => 'id', 'direction' => 'desc']], $observations[0][3]);
    }

    public function test_token_issuance_failure_rolls_back_user_token_attempt_and_consumption_then_retry_can_succeed(): void
    {
        $this->challenge('654321');
        PersonalAccessToken::created(function (): never {
            throw new RuntimeException('Synthetic token issuance failure.');
        });
        try {
            $this->verifyOtp('654321')->assertStatus(500)->assertJsonPath('code', 'server_error');
        } finally {
            PersonalAccessToken::flushEventListeners();
        }
        $this->assertDatabaseCount('users', 0);
        $this->assertDatabaseCount('personal_access_tokens', 0);
        $this->assertNull(OtpCode::query()->sole()->consumed_at);
        $this->assertSame(0, OtpCode::query()->sole()->attempts);
        $this->verifyOtp('654321')->assertOk();
    }

    public function test_consumption_failure_rolls_back_the_already_created_token_and_user(): void
    {
        $this->challenge('654321');
        OtpCode::saving(function (OtpCode $challenge): void {
            if ($challenge->consumed_at !== null) {
                throw new RuntimeException('Synthetic consumption failure.');
            }
        });
        try {
            $this->verifyOtp('654321')->assertStatus(500);
        } finally {
            OtpCode::flushEventListeners();
        }
        $this->assertDatabaseCount('users', 0);
        $this->assertDatabaseCount('personal_access_tokens', 0);
        $this->assertNull(OtpCode::query()->sole()->consumed_at);
        $this->assertSame(0, OtpCode::query()->sole()->attempts);
    }

    public function test_sender_failure_rolls_back_resend_invalidation_and_returns_no_fake_success(): void
    {
        $old = $this->challenge('654321');
        $this->sms->fail = true;
        $this->requestOtp()->assertStatus(503)->assertJsonPath('code', 'service_unavailable');
        $this->assertDatabaseCount('otp_codes', 1);
        $this->assertNull($old->fresh()->consumed_at);
        $this->assertDatabaseCount('users', 0);
    }

    public function test_fixed_code_works_only_in_local_even_if_the_request_claims_another_environment(): void
    {
        $this->app['env'] = 'local';
        config(['app.debug' => false]);
        $this->requestOtp()->assertNoContent();
        $this->assertSame('123456', $this->sms->latestCode());
        $this->verifyOtp('123456', ['APP_ENV' => 'production', 'debug' => false])->assertOk();
    }

    #[DataProvider('nonlocalEnvironments')]
    public function test_nonlocal_codes_are_secure_random_and_copied_local_challenges_are_rejected_even_with_debug_true(string $environment): void
    {
        $this->app['env'] = $environment;
        config(['app.debug' => true]);
        $this->requestOtp()->assertNoContent();
        $code = $this->sms->latestCode();
        $this->assertMatchesRegularExpression('/\A[0-9]{6}\z/', $code);
        $this->assertNotSame('123456', $code);
        OtpCode::query()->sole()->update(['code_hash' => Hash::make('123456')]);
        $this->assertInvalidOtp($this->verifyOtp('123456', ['APP_ENV' => 'local', 'debug' => true]));
        $this->assertSame(1, OtpCode::query()->sole()->attempts);
        OtpCode::query()->sole()->update(['code_hash' => Hash::make($code)]);
        $this->verifyOtp($code)->assertOk();
    }

    public static function nonlocalEnvironments(): array
    {
        return ['testing' => ['testing'], 'staging' => ['staging'], 'production' => ['production']];
    }

    public function test_staging_log_records_a_challenge_but_never_permits_the_local_shortcut(): void
    {
        $this->app['env'] = 'staging';
        config(['app.debug' => false, 'otp.sms_driver' => 'log']);
        $this->app->forgetInstance(SmsSender::class);
        Log::spy();
        $this->requestOtp()->assertNoContent();
        Log::shouldHaveReceived('info')->once()->with('Sandbox OTP challenge issued.');
        $this->assertFalse(Hash::check('123456', OtpCode::query()->sole()->code_hash));
        $this->assertInvalidOtp($this->verifyOtp('123456'));
        $this->assertDatabaseCount('personal_access_tokens', 0);
    }

    public function test_production_limits_cover_requests_attempts_and_expiry_with_an_injected_sender(): void
    {
        $this->app['env'] = 'production';
        config(['app.debug' => false]);
        $this->freezeSecond();
        $this->requestOtp()->assertNoContent();
        $code = $this->sms->latestCode();
        for ($i = 0; $i < 5; $i++) {
            $this->assertInvalidOtp($this->verifyOtp('123456'));
        }
        $this->assertInvalidOtp($this->verifyOtp($code));
        $this->assertSame(5, OtpCode::query()->sole()->attempts);
        $this->requestOtp()->assertNoContent();
        $this->travel(300)->seconds();
        $this->assertInvalidOtp($this->verifyOtp($this->sms->latestCode()));
        $this->requestOtp()->assertNoContent();
        $this->requestOtp()->assertTooManyRequests()->assertHeader('Retry-After');
        $this->assertDatabaseCount('personal_access_tokens', 0);
        $this->travel(301)->seconds();
        $this->requestOtp()->assertNoContent();
    }

    public static function unavailableDrivers(): array
    {
        return [['testing', 'log'], ['production', 'log'], ['local', 'none'], ['staging', 'none'], ['production', 'none']];
    }

    #[DataProvider('unavailableDrivers')]
    public function test_unavailable_sms_fails_safe_even_with_debug_true(string $environment, string $driver): void
    {
        $this->app['env'] = $environment;
        config(['app.debug' => true, 'otp.sms_driver' => $driver]);
        $this->app->forgetInstance(SmsSender::class);
        $response = $this->requestOtp()->assertStatus(503)->assertJsonPath('code', 'service_unavailable');
        $this->assertSame(['code', 'message', 'errors'], array_keys($response->json()));
        $this->assertIsObject(json_decode($response->getContent())->errors);
        $this->assertDatabaseCount('otp_codes', 0);
        $this->assertDatabaseCount('users', 0);
    }

    public function test_unconfigured_provider_fails_closed_without_sensitive_debug_output_or_logs(): void
    {
        config(['app.debug' => true, 'otp.sms_driver' => 'not-implemented']);
        $this->app->forgetInstance(SmsSender::class);
        Log::spy();
        $this->requestOtp()->assertStatus(503)->assertJsonPath('code', 'service_unavailable');
        $this->assertDatabaseCount('otp_codes', 0);
        Log::shouldNotHaveReceived('error');
        Log::shouldNotHaveReceived('info');
        Log::shouldNotHaveReceived('debug');
        Log::shouldNotHaveReceived('log');
    }

    #[DataProvider('cacheFailurePhases')]
    public function test_cache_lock_read_and_write_failures_are_safe_503_and_never_admit_requests(string $phase): void
    {
        $store = new OtpFailingArrayStore($phase);
        Cache::extend('otp-failing', fn () => new Repository($store));
        config(['app.debug' => true, 'cache.default' => 'otp-failing', 'cache.stores.otp-failing' => ['driver' => 'otp-failing']]);
        Log::spy();
        $response = $this->requestOtp()->assertStatus(503)->assertJsonPath('code', 'service_unavailable');
        foreach ([self::PHONE, '654321', 'synthetic-token'] as $secret) {
            $this->assertStringNotContainsString($secret, $response->getContent());
        }
        $this->assertDatabaseCount('otp_codes', 0);
        $this->assertSame([], $this->sms->messages);
        $this->assertSame([], $store->locks);
        foreach (['info', 'debug', 'error', 'warning', 'log'] as $method) {
            Log::shouldNotHaveReceived($method);
        }
    }

    public static function cacheFailurePhases(): array
    {
        return ['lock unavailable' => ['lock'], 'quota read unavailable' => ['read'], 'quota write unavailable' => ['write']];
    }

    public function test_missing_hmac_secret_fails_closed_without_cache_keys_or_challenges(): void
    {
        config(['app.key' => '']);
        $this->requestOtp()->assertStatus(503)->assertJsonPath('code', 'service_unavailable');
        $this->assertSame([], Cache::getStore()->all());
        $this->assertDatabaseCount('otp_codes', 0);
    }

    public function test_reportable_issuance_failures_never_echo_or_log_phone_code_token_or_raw_payload_even_with_debug_true(): void
    {
        config(['app.debug' => true]);
        $this->challenge('654321');
        Log::spy();
        PersonalAccessToken::created(function (): never {
            throw new RuntimeException('Synthetic sensitive payload +994501234567 654321 synthetic-token.');
        });
        try {
            $response = $this->verifyOtp('654321', ['payload' => 'synthetic-payload']);
            $response->assertStatus(500)->assertJsonPath('code', 'server_error');
            foreach ([self::PHONE, '654321', 'synthetic-token', 'synthetic-payload'] as $secret) {
                $this->assertStringNotContainsString($secret, $response->getContent());
            }
        } finally {
            PersonalAccessToken::flushEventListeners();
        }
        Log::shouldHaveReceived('error')->once()->with('API request failed.', ['code' => 'server_error', 'status' => 500]);
        foreach (['info', 'debug', 'warning', 'log', 'withContext', 'shareContext'] as $method) {
            Log::shouldNotHaveReceived($method);
        }
    }

    #[DataProvider('errorLocales')]
    public function test_wrong_code_field_errors_are_localized_without_raw_validation_keys(string $locale, string $message): void
    {
        $this->withHeader('Accept-Language', $locale);
        $response = $this->verifyOtp('654321');
        $this->assertInvalidOtp($response);
        $response->assertHeader('Content-Language', $locale)->assertJsonPath('errors.code', [$message]);
        $this->assertStringNotContainsString('validation.', $response->getContent());
    }

    public static function errorLocales(): array
    {
        return [
            'az' => ['az', 'Kod yanlışdır və ya artıq etibarlı deyil. Yeni kod istəyin.'],
            'en' => ['en', 'The code is incorrect or no longer valid. Request a new code.'],
            'ru' => ['ru', 'Код неверен или больше не действителен. Запросите новый код.'],
        ];
    }

    public function test_configured_review_account_works_in_production_without_sms_and_preserves_limits(): void
    {
        $reviewPhone = '+994509999999';
        $reviewCode = '482910';
        $this->app['env'] = 'production';
        config([
            'app.debug' => false,
            'otp.sms_driver' => 'none',
            'otp.review_phone' => $reviewPhone,
            'otp.review_code' => $reviewCode,
        ]);
        $this->app->forgetInstance(SmsSender::class);

        $this->requestOtp($reviewPhone)->assertNoContent();
        $this->assertInvalidOtp($this->verifyOtp('000000', [], $reviewPhone));
        $this->verifyOtp($reviewCode, [], $reviewPhone)
            ->assertOk()
            ->assertJsonPath('user.phone', $reviewPhone);

        // Single-use: replaying the same consumed challenge must fail.
        $this->assertInvalidOtp($this->verifyOtp($reviewCode, [], $reviewPhone));

        // Non-review numbers still require a real SMS driver and fail closed with 503.
        $this->requestOtp(self::PHONE, '192.0.2.11')->assertStatus(503)->assertJsonPath('code', 'service_unavailable');
    }

    public function test_review_account_rejects_local_code_or_malformed_configuration(): void
    {
        $reviewPhone = '+994509999999';
        $this->app['env'] = 'production';
        config([
            'app.debug' => false,
            'otp.sms_driver' => 'none',
            'otp.review_phone' => $reviewPhone,
            'otp.review_code' => '123456',
        ]);
        $this->app->forgetInstance(SmsSender::class);

        $this->requestOtp($reviewPhone)->assertStatus(503)->assertJsonPath('code', 'service_unavailable');
        $this->assertDatabaseCount('otp_codes', 0);
    }

    private function requestOtp(string $phone = self::PHONE, string $ip = '192.0.2.10'): TestResponse
    {
        return $this->withServerVariables(['REMOTE_ADDR' => $ip])->postJson('/api/v1/auth/otp/request', ['phone' => $phone]);
    }

    private function verifyOtp(string $code, array $extra = [], string $phone = self::PHONE): TestResponse
    {
        return $this->postJson('/api/v1/auth/otp/verify', ['phone' => $phone, 'code' => $code, ...$extra]);
    }

    private function challenge(string $code, array $attributes = []): OtpCode
    {
        return OtpCode::query()->create([
            'phone' => self::PHONE, 'code_hash' => Hash::make($code),
            'expires_at' => now()->addMinutes(5), 'attempts' => 0, ...$attributes,
        ]);
    }

    private function differentCode(string $code): string
    {
        return $code === '654321' ? '987654' : '654321';
    }

    private function cacheKey(string $kind, string $value): string
    {
        return 'otp:'.$kind.':'.hash_hmac('sha256', $value, (string) config('app.key'));
    }

    private function assertInvalidOtp(TestResponse $response): void
    {
        $response->assertUnprocessable()->assertJsonPath('code', 'validation_failed')->assertJsonValidationErrors('code');
        $this->assertSame(['code', 'message', 'errors'], array_keys($response->json()));
        $this->assertSame(['code'], array_keys($response->json('errors')));
    }

    private function assertRateLimited(TestResponse $response, int $retryAfter): void
    {
        $response->assertStatus(429)->assertHeader('Retry-After', (string) $retryAfter)
            ->assertJsonPath('code', 'rate_limited');
    }
}

final class OtpTestSmsSender implements SmsSender
{
    public array $messages = [];

    public bool $fail = false;

    public function send(#[\SensitiveParameter] string $phone, #[\SensitiveParameter] string $code): void
    {
        if ($this->fail) {
            throw new ServiceUnavailableHttpException;
        }
        $this->messages[] = ['phone' => $phone, 'code' => $code];
    }

    public function latestCode(): string
    {
        return $this->messages[array_key_last($this->messages)]['code'];
    }
}

final class OtpFailingArrayStore extends ArrayStore
{
    public function __construct(private readonly string $phase)
    {
        parent::__construct();
    }

    public function lock($name, $seconds = 0, $owner = null)
    {
        if ($this->phase === 'lock') {
            throw new RuntimeException('Synthetic cache failure +994501234567 654321 synthetic-token.');
        }

        return parent::lock($name, $seconds, $owner);
    }

    public function get($key)
    {
        if ($this->phase === 'read') {
            throw new RuntimeException('Synthetic cache failure +994501234567 654321 synthetic-token.');
        }

        return parent::get($key);
    }

    public function increment($key, $value = 1)
    {
        if ($this->phase === 'write') {
            throw new RuntimeException('Synthetic cache failure +994501234567 654321 synthetic-token.');
        }

        return parent::increment($key, $value);
    }
}

final class OtpTracingArrayStore extends ArrayStore
{
    public array $requestedLocks = [];

    public array $quotaLockCounts = [];

    public ?\Closure $onFirstIncrement = null;

    public function lock($name, $seconds = 0, $owner = null)
    {
        $this->requestedLocks[] = $name;

        return parent::lock($name, $seconds, $owner);
    }

    public function get($key)
    {
        if (str_starts_with($key, 'otp:')) {
            $this->quotaLockCounts[] = count(array_filter(array_keys($this->locks), fn (string $key): bool => str_ends_with($key, ':admission')));
        }

        return parent::get($key);
    }

    public function increment($key, $value = 1)
    {
        if ($this->onFirstIncrement !== null) {
            $callback = $this->onFirstIncrement;
            $this->onFirstIncrement = null;
            $callback();
        }

        return parent::increment($key, $value);
    }
}
