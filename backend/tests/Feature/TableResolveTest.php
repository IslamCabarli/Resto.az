<?php

namespace Tests\Feature;

use Carbon\CarbonImmutable;
use Illuminate\Database\Events\QueryExecuted;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\Support\RestaurantFixtures;
use Tests\TestCase;

class TableResolveTest extends TestCase
{
    use RefreshDatabase;
    use RestaurantFixtures;

    protected function beforeRefreshingDatabase(): void
    {
        // Fail before RefreshDatabase can invoke migrate:fresh on any target.
        $this->assertTrue(app()->environment('testing'));
        $this->assertSame('sqlite', config('database.default'));
        $this->assertSame(':memory:', config('database.connections.sqlite.database'));
        $url = config('database.connections.sqlite.url');
        $this->assertTrue($url === null || $url === '');
        $this->assertSame('array', config('cache.default'));
    }

    protected function setUp(): void
    {
        parent::setUp();
        // Symfony's synthetic Request::create otherwise injects an EN header.
        // An omitted test header must exercise the real API's default-AZ path.
        $this->withServerVariables(['HTTP_ACCEPT_LANGUAGE' => '']);
        $this->travelTo(CarbonImmutable::parse('2026-12-15 12:00:00 UTC'));
    }

    protected function tearDown(): void
    {
        $this->travelBack();
        parent::tearDown();
    }

    public function test_resolve_has_exact_nested_public_shape_and_never_returns_the_token_or_private_fields(): void
    {
        $restaurant = $this->restaurantFixture();
        $table = $this->tableFixture($restaurant);
        $item = $this->itemFixture($this->categoryFixture($restaurant), ['is_available' => false]);
        $this->discountFixture($restaurant, $item);
        Log::spy();

        $response = $this->getJson($this->resolveUrl($table->qr_token))->assertOk();

        $this->assertTrue($response->headers->hasCacheControlDirective('no-store'));
        $this->assertSame(['data'], array_keys($response->json()));
        $this->assertSame(['restaurant', 'table'], array_keys($response->json('data')));
        $this->assertRestaurantPayload($response->json('data.restaurant'), $restaurant, hasDiscounts: true, budget: 0);
        $this->assertSame(['id', 'number'], array_keys($response->json('data.table')));
        $this->assertSame(['id' => $table->id, 'number' => 7], $response->json('data.table'));
        $this->assertFalse(str_contains($response->getContent(), $table->qr_token));
        foreach (['qr_token', 'restaurant_id', 'user', 'staff_users', 'status', 'location'] as $private) {
            $response->assertJsonMissingPath('data.'.$private)
                ->assertJsonMissingPath('data.table.'.$private)->assertJsonMissingPath('data.restaurant.'.$private);
        }
        foreach (['debug', 'info', 'notice', 'warning', 'error', 'critical', 'alert', 'emergency', 'log'] as $level) {
            Log::shouldNotHaveReceived($level);
        }
    }

    #[DataProvider('languages')]
    public function test_resolve_uses_localized_restaurant_resource(?string $header, string $locale): void
    {
        $restaurant = $this->restaurantFixture();
        $table = $this->tableFixture($restaurant);
        $headers = $header === null ? [] : ['Accept-Language' => $header];
        $response = $this->getJson($this->resolveUrl($table->qr_token), $headers)->assertOk()
            ->assertHeader('Content-Language', $locale);
        $this->assertRestaurantPayload($response->json('data.restaurant'), $restaurant, $locale);
    }

    public static function languages(): array
    {
        return [[null, 'az'], ['az', 'az'], ['en', 'en'], ['ru', 'ru'], ['fr', 'az']];
    }

    #[DataProvider('fallbackLanguages')]
    public function test_resolve_falls_back_to_az_when_requested_translation_is_missing(string $locale): void
    {
        $restaurant = $this->restaurantFixture();
        $table = $this->tableFixture($restaurant);
        DB::table('restaurant_translations')->where('restaurant_id', $restaurant->id)->where('locale', $locale)->delete();

        $response = $this->getJson($this->resolveUrl($table->qr_token), ['Accept-Language' => $locale])->assertOk();
        $this->assertRestaurantPayload($response->json('data.restaurant'), $restaurant);
    }

    public static function fallbackLanguages(): array
    {
        return [['en'], ['ru']];
    }

    #[DataProvider('inactiveStatuses')]
    public function test_a_known_table_in_an_inactive_restaurant_is_not_found(string $status): void
    {
        $restaurant = $this->restaurantFixture(['status' => $status]);
        $table = $this->tableFixture($restaurant);

        $response = $this->getJson($this->resolveUrl($table->qr_token))->assertNotFound()
            ->assertJsonPath('code', 'not_found')->assertJsonMissingPath('data');
        $this->assertSame(['code', 'message', 'errors'], array_keys($response->json()));
        $this->assertIsObject(json_decode($response->getContent())->errors);
        $this->assertFalse(str_contains($response->getContent(), $table->qr_token));
    }

    public static function inactiveStatuses(): array
    {
        return [['draft'], ['suspended']];
    }

    public function test_unknown_token_returns_normalized_not_found_without_reflecting_or_logging_it(): void
    {
        $token = 'unknown-synthetic-qr-fixture';
        Log::spy();
        $response = $this->getJson($this->resolveUrl($token))->assertNotFound()->assertJsonPath('code', 'not_found');
        $this->assertSame(['code', 'message', 'errors'], array_keys($response->json()));
        $this->assertIsObject(json_decode($response->getContent())->errors);
        $this->assertFalse(str_contains($response->getContent(), $token));
        foreach (['debug', 'info', 'notice', 'warning', 'error', 'critical', 'alert', 'emergency', 'log'] as $level) {
            Log::shouldNotHaveReceived($level);
        }
    }

    #[DataProvider('invalidQueries')]
    public function test_missing_empty_non_string_and_oversized_tokens_fail_validation_before_lookup(string $query): void
    {
        $lookups = 0;
        DB::connection()->beforeExecuting(function (string $sql) use (&$lookups): void {
            if (str_contains(strtolower($sql), 'tables')) {
                $lookups++;
                throw new \LogicException('Unexpected table lookup.');
            }
        });

        $response = $this->getJson('/api/v1/tables/resolve'.$query)->assertUnprocessable()
            ->assertJsonPath('code', 'validation_failed');
        $this->assertSame(['code', 'message', 'errors'], array_keys($response->json()));
        $this->assertIsObject(json_decode($response->getContent())->errors);
        $this->assertSame(['token'], array_keys($response->json('errors')));
        $this->assertIsArray($response->json('errors.token'));
        $this->assertSame(0, $lookups);
    }

    public static function invalidQueries(): array
    {
        return [
            'missing' => [''], 'empty' => ['?token='], 'whitespace' => ['?token=%20%20'],
            'array' => ['?token[]=synthetic'], 'nested array' => ['?token[key][nested]=synthetic'],
            '256 chars' => ['?token='.str_repeat('x', 256)],
            '256 multibyte chars' => ['?token='.rawurlencode(str_repeat('я', 256))],
        ];
    }

    public function test_query_token_is_required_even_if_a_get_json_body_contains_a_known_token(): void
    {
        $table = $this->tableFixture($this->restaurantFixture());
        $this->json('GET', '/api/v1/tables/resolve', ['token' => $table->qr_token])->assertUnprocessable()
            ->assertJsonPath('code', 'validation_failed');
    }

    public function test_a_255_character_token_fits_the_column_and_is_resolvable(): void
    {
        $table = $this->tableFixture($this->restaurantFixture(), ['qr_token' => str_repeat('x', 255)]);
        $response = $this->getJson($this->resolveUrl($table->qr_token))->assertOk()
            ->assertJsonPath('data.table.id', $table->id);
        $this->assertFalse(str_contains($response->getContent(), $table->qr_token));
    }

    public function test_short_and_255_character_unknown_strings_are_not_invalid_input(): void
    {
        foreach (['x', str_repeat('y', 255), str_repeat('я', 255)] as $token) {
            $this->getJson($this->resolveUrl($token))->assertNotFound()->assertJsonPath('code', 'not_found');
        }
    }

    public function test_guest_and_invalid_bearers_can_resolve_a_table(): void
    {
        $table = $this->tableFixture($this->restaurantFixture());
        foreach ([null, 'invalid-public-fixture', '9223372036854775808|x'] as $bearer) {
            $headers = $bearer === null ? [] : ['Authorization' => 'Bearer '.$bearer];
            $this->getJson($this->resolveUrl($table->qr_token), $headers)->assertOk()->assertJsonPath('data.table.id', $table->id);
        }
    }

    public function test_resolved_restaurant_has_discounts_uses_dates_and_rejects_cross_restaurant_links(): void
    {
        $restaurant = $this->restaurantFixture();
        $other = $this->restaurantFixture();
        $table = $this->tableFixture($restaurant);
        $ownItem = $this->itemFixture($this->categoryFixture($restaurant));
        $otherItem = $this->itemFixture($this->categoryFixture($other));
        $at = CarbonImmutable::now();
        $this->discountFixture($restaurant, $otherItem, 90);
        $this->discountFixture($other, $ownItem, 90);
        $this->discountFixture($restaurant, $ownItem, 15, $at->subDays(2), $at->subDay());
        $this->discountFixture($restaurant, $ownItem, 15, $at->addDay(), $at->addDays(2));

        $this->getJson($this->resolveUrl($table->qr_token))->assertOk()->assertJsonPath('data.restaurant.has_discounts', false);
        $this->discountFixture($restaurant, $ownItem, 15, $at->subMinute(), $at);
        $this->getJson($this->resolveUrl($table->qr_token))->assertOk()->assertJsonPath('data.restaurant.has_discounts', true);
    }

    public function test_resolve_uses_a_single_immutable_clock_snapshot_before_table_and_restaurant_queries(): void
    {
        $restaurant = $this->restaurantFixture();
        $table = $this->tableFixture($restaurant);
        $at = CarbonImmutable::now();
        $this->discountFixture($restaurant, $this->itemFixture($this->categoryFixture($restaurant)), 15, $at->subMinute(), $at);
        $advanced = false;
        DB::listen(function (QueryExecuted $query) use ($at, &$advanced): void {
            if (! $advanced && str_contains($query->sql, 'tables')) {
                $advanced = true;
                CarbonImmutable::setTestNow($at->addDay());
            }
        });

        $this->getJson($this->resolveUrl($table->qr_token))->assertOk()->assertJsonPath('data.restaurant.has_discounts', true);
        $this->assertTrue($advanced);
    }

    public function test_resolve_query_count_does_not_grow_with_menu_size_or_table_count(): void
    {
        $restaurant = $this->restaurantFixture();
        $table = $this->tableFixture($restaurant);
        $this->discountFixture($restaurant, $this->itemFixture($this->categoryFixture($restaurant)));
        $queries = 0;
        DB::listen(function (QueryExecuted $query) use (&$queries): void {
            if (str_starts_with(strtolower(ltrim($query->sql)), 'select')) {
                $queries++;
            }
        });
        $this->getJson($this->resolveUrl($table->qr_token))->assertOk();
        $small = $queries;
        for ($number = 20; $number < 25; $number++) {
            $this->tableFixture($restaurant, ['number' => $number]);
            $category = $this->categoryFixture($restaurant);
            for ($itemNumber = 0; $itemNumber < 4; $itemNumber++) {
                $this->discountFixture($restaurant, $this->itemFixture($category));
            }
        }
        $queries = 0;
        $this->getJson($this->resolveUrl($table->qr_token))->assertOk();
        $this->assertSame($small, $queries);
        $this->assertTrue($queries > 0 && $queries <= 4);
    }

    private function resolveUrl(string $token): string
    {
        return '/api/v1/tables/resolve?'.http_build_query(['token' => $token]);
    }
}
