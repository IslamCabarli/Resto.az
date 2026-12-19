<?php

namespace Tests\Feature;

use App\Models\Cuisine;
use Carbon\CarbonImmutable;
use Illuminate\Database\Events\QueryExecuted;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\Support\RestaurantFixtures;
use Tests\TestCase;

class RestaurantCatalogTest extends TestCase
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

    public function test_detail_has_exact_public_envelope_codes_types_and_stored_average(): void
    {
        $restaurant = $this->restaurantFixture(['cover_image_url' => 'https://example.test/cover.jpg']);
        $cuisines = collect(['grill', 'azerbaijani'])->map(fn (string $code) => Cuisine::factory()->create(['code' => $code]));
        $restaurant->cuisines()->attach($cuisines->pluck('id')->all());
        $item = $this->itemFixture($this->categoryFixture($restaurant), ['price_minor' => 4321]);
        $this->discountFixture($restaurant, $item);

        $response = $this->getJson('/api/v1/restaurants/'.$restaurant->id)->assertOk();

        $this->assertSame(['data'], array_keys($response->json()));
        $this->assertRestaurantPayload($response->json('data'), $restaurant, hasDiscounts: true, cuisines: ['azerbaijani', 'grill']);
        $response->assertHeader('Content-Language', 'az')->assertHeader('Vary', 'Accept-Language');
        $this->assertSame(4321, $restaurant->fresh()->avg_price_per_person_minor);
    }

    #[DataProvider('languages')]
    public function test_detail_and_menu_use_requested_supported_language_or_default(?string $header, string $locale): void
    {
        $restaurant = $this->restaurantFixture();
        $category = $this->categoryFixture($restaurant);
        $item = $this->itemFixture($category);
        $headers = $header === null ? [] : ['Accept-Language' => $header];

        $detail = $this->getJson('/api/v1/restaurants/'.$restaurant->id, $headers)->assertOk();
        $this->assertRestaurantPayload($detail->json('data'), $restaurant, $locale, budget: 1001);
        $detail->assertHeader('Content-Language', $locale);
        $this->getJson('/api/v1/restaurants/'.$restaurant->id.'/menu', $headers)->assertOk()->assertExactJson([
            'data' => [[
                'id' => $category->id, 'name' => 'Category '.$locale,
                'items' => [[
                    'id' => $item->id, 'name' => 'Item '.$locale, 'description' => 'Item description '.$locale,
                    'price_minor' => 1001, 'discount_percent' => null, 'discounted_price_minor' => null,
                    'image_url' => null, 'is_available' => true,
                ]],
            ]],
        ])->assertHeader('Content-Language', $locale);
    }

    public static function languages(): array
    {
        return [
            'default' => [null, 'az'], 'az' => ['az', 'az'], 'en' => ['en', 'en'], 'ru' => ['ru', 'ru'],
            'regional' => ['RU-ru', 'ru'], 'unsupported' => ['fr', 'az'],
            'quality' => ['en;q=0.4,ru;q=0.9', 'ru'],
        ];
    }

    #[DataProvider('fallbackLanguages')]
    public function test_missing_requested_translations_fall_back_to_az(string $locale): void
    {
        $restaurant = $this->restaurantFixture();
        $category = $this->categoryFixture($restaurant);
        $item = $this->itemFixture($category);
        foreach (['restaurant_translations', 'menu_category_translations', 'menu_item_translations'] as $table) {
            DB::table($table)->where('locale', $locale)->delete();
        }

        $detail = $this->getJson('/api/v1/restaurants/'.$restaurant->id, ['Accept-Language' => $locale])->assertOk();
        $this->assertRestaurantPayload($detail->json('data'), $restaurant, budget: 1001);
        $detail->assertHeader('Content-Language', $locale);
        $this->getJson('/api/v1/restaurants/'.$restaurant->id.'/menu', ['Accept-Language' => $locale])->assertOk()
            ->assertJsonPath('data.0.name', 'Category az')
            ->assertJsonPath('data.0.items.0.name', 'Item az')
            ->assertJsonPath('data.0.items.0.description', 'Item description az')
            ->assertJsonPath('data.0.items.0.id', $item->id);
    }

    public static function fallbackLanguages(): array
    {
        return [['en'], ['ru']];
    }

    public function test_empty_menu_is_a_data_array_without_meta(): void
    {
        $restaurant = $this->restaurantFixture();
        $this->getJson('/api/v1/restaurants/'.$restaurant->id.'/menu')->assertOk()->assertExactJson(['data' => []]);
    }

    public function test_menu_orders_categories_and_items_by_sort_then_id_and_keeps_unavailable_items(): void
    {
        $restaurant = $this->restaurantFixture();
        $late = $this->categoryFixture($restaurant, ['sort' => 20]);
        $first = $this->categoryFixture($restaurant, ['sort' => 1, 'kind' => 'starter']);
        $second = $this->categoryFixture($restaurant, ['sort' => 1]);
        $lateItem = $this->itemFixture($first, ['sort' => 20]);
        $firstItem = $this->itemFixture($first, ['sort' => 1, 'is_available' => false]);
        $secondItem = $this->itemFixture($first, ['sort' => 1, 'image_url' => 'https://example.test/item.jpg']);
        $this->discountFixture($restaurant, $firstItem, 50);

        $response = $this->getJson('/api/v1/restaurants/'.$restaurant->id.'/menu')->assertOk();
        $data = $response->json('data');
        $this->assertSame(['data'], array_keys($response->json()));
        $this->assertSame([$first->id, $second->id, $late->id], array_column($data, 'id'));
        $this->assertSame([$firstItem->id, $secondItem->id, $lateItem->id], array_column($data[0]['items'], 'id'));
        $this->assertSame(['id', 'name', 'items'], array_keys($data[0]));
        $this->assertSame(['id', 'name', 'description', 'price_minor', 'discount_percent', 'discounted_price_minor', 'image_url', 'is_available'], array_keys($data[0]['items'][0]));
        $this->assertFalse($data[0]['items'][0]['is_available']);
        $this->assertSame(50, $data[0]['items'][0]['discount_percent']);
        $this->assertSame(501, $data[0]['items'][0]['discounted_price_minor']);
        $this->assertSame('https://example.test/item.jpg', $data[0]['items'][1]['image_url']);
        $this->assertSame([], $data[1]['items']);
        $this->getJson('/api/v1/restaurants/'.$restaurant->id)->assertOk()->assertJsonPath('data.has_discounts', true);
    }

    #[DataProvider('roundingCases')]
    public function test_discount_prices_use_integer_half_up_rounding(int $price, int $percent, int $expected): void
    {
        $restaurant = $this->restaurantFixture();
        $item = $this->itemFixture($this->categoryFixture($restaurant), ['price_minor' => $price]);
        $this->discountFixture($restaurant, $item, $percent);

        $response = $this->getJson('/api/v1/restaurants/'.$restaurant->id.'/menu')->assertOk()
            ->assertJsonPath('data.0.items.0.price_minor', $price)
            ->assertJsonPath('data.0.items.0.discount_percent', $percent)
            ->assertJsonPath('data.0.items.0.discounted_price_minor', $expected);
        $this->assertIsInt($response->json('data.0.items.0.discounted_price_minor'));
    }

    public static function roundingCases(): array
    {
        return [
            'zero' => [0, 1, 0], 'tie up' => [1, 50, 1], 'below tie' => [1, 51, 0],
            'two minor tie' => [2, 25, 2], 'odd half' => [101, 50, 51],
            'ordinary' => [1001, 15, 851], 'one percent' => [99, 1, 98],
            'max percent' => [100, 90, 10], 'int32 boundary' => [2147483647, 90, 214748365],
        ];
    }

    #[DataProvider('discountWindows')]
    public function test_discount_windows_are_inclusive_and_absent_or_outside_discounts_are_null(?int $startsOffset, ?int $endsOffset, bool $active): void
    {
        $restaurant = $this->restaurantFixture();
        $item = $this->itemFixture($this->categoryFixture($restaurant));
        if ($startsOffset !== null && $endsOffset !== null) {
            $at = CarbonImmutable::now();
            $this->discountFixture($restaurant, $item, 15, $at->addSeconds($startsOffset), $at->addSeconds($endsOffset));
        }

        $this->getJson('/api/v1/restaurants/'.$restaurant->id.'/menu')->assertOk()
            ->assertJsonPath('data.0.items.0.discount_percent', $active ? 15 : null)
            ->assertJsonPath('data.0.items.0.discounted_price_minor', $active ? 851 : null);
        $this->getJson('/api/v1/restaurants/'.$restaurant->id)->assertOk()->assertJsonPath('data.has_discounts', $active);
    }

    public static function discountWindows(): array
    {
        return [
            'none' => [null, null, false], 'starts now' => [0, 60, true], 'ends now' => [-60, 0, true],
            'single instant' => [0, 0, true], 'expired' => [-60, -1, false], 'future' => [1, 60, false],
        ];
    }

    public function test_fractional_second_after_end_does_not_disagree_between_menu_and_detail(): void
    {
        $restaurant = $this->restaurantFixture();
        $item = $this->itemFixture($this->categoryFixture($restaurant));
        $at = CarbonImmutable::now();
        $this->discountFixture($restaurant, $item, 15, $at->subMinute(), $at);
        $this->travelTo($at->addMicroseconds(500000));

        $this->getJson('/api/v1/restaurants/'.$restaurant->id.'/menu')->assertOk()
            ->assertJsonPath('data.0.items.0.discount_percent', null)
            ->assertJsonPath('data.0.items.0.discounted_price_minor', null);
        $this->getJson('/api/v1/restaurants/'.$restaurant->id)->assertOk()->assertJsonPath('data.has_discounts', false);
    }

    public function test_overlaps_choose_highest_active_percent_not_sum_or_expired_maximum(): void
    {
        $restaurant = $this->restaurantFixture();
        $item = $this->itemFixture($this->categoryFixture($restaurant));
        foreach ([15, 50, 25] as $percent) {
            $this->discountFixture($restaurant, $item, $percent);
        }
        $at = CarbonImmutable::now();
        $this->discountFixture($restaurant, $item, 90, $at->subDays(2), $at->subDay());

        $this->getJson('/api/v1/restaurants/'.$restaurant->id.'/menu')->assertOk()
            ->assertJsonPath('data.0.items.0.discount_percent', 50)
            ->assertJsonPath('data.0.items.0.discounted_price_minor', 501);
    }

    public function test_cross_restaurant_discount_links_do_not_leak_into_prices_or_has_discounts(): void
    {
        $restaurant = $this->restaurantFixture();
        $other = $this->restaurantFixture();
        $ownItem = $this->itemFixture($this->categoryFixture($restaurant));
        $otherItem = $this->itemFixture($this->categoryFixture($other));
        $this->discountFixture($other, $ownItem, 90);
        $this->discountFixture($restaurant, $otherItem, 80);

        foreach ([$restaurant, $other] as $entry) {
            $this->getJson('/api/v1/restaurants/'.$entry->id)->assertOk()->assertJsonPath('data.has_discounts', false);
            $this->getJson('/api/v1/restaurants/'.$entry->id.'/menu')->assertOk()
                ->assertJsonCount(1, 'data')->assertJsonCount(1, 'data.0.items')
                ->assertJsonPath('data.0.items.0.discount_percent', null)
                ->assertJsonPath('data.0.items.0.discounted_price_minor', null);
        }
    }

    public function test_a_menu_response_uses_one_immutable_time_snapshot_across_queries(): void
    {
        $restaurant = $this->restaurantFixture();
        $item = $this->itemFixture($this->categoryFixture($restaurant));
        $at = CarbonImmutable::now();
        $this->discountFixture($restaurant, $item, 15, $at->subMinute(), $at);
        $advanced = false;
        DB::listen(function (QueryExecuted $query) use ($at, &$advanced): void {
            if (! $advanced && str_contains($query->sql, 'restaurants')) {
                $advanced = true;
                CarbonImmutable::setTestNow($at->addDay());
            }
        });

        $this->getJson('/api/v1/restaurants/'.$restaurant->id.'/menu')->assertOk()
            ->assertJsonPath('data.0.items.0.discount_percent', 15);
        $this->assertTrue($advanced);
    }

    #[DataProvider('inactiveStatuses')]
    public function test_inactive_restaurants_are_not_found_for_detail_and_menu(string $status): void
    {
        $restaurant = $this->restaurantFixture(['status' => $status]);
        $this->itemFixture($this->categoryFixture($restaurant));
        foreach (['', '/menu'] as $suffix) {
            $response = $this->getJson('/api/v1/restaurants/'.$restaurant->id.$suffix)->assertNotFound()
                ->assertJsonPath('code', 'not_found');
            $this->assertSame(['code', 'message', 'errors'], array_keys($response->json()));
            $this->assertIsObject(json_decode($response->getContent())->errors);
            $response->assertJsonMissingPath('data');
        }
    }

    public static function inactiveStatuses(): array
    {
        return [['draft'], ['suspended']];
    }

    public function test_unknown_restaurant_is_normalized_not_found_for_both_paths(): void
    {
        foreach (['', '/menu'] as $suffix) {
            $response = $this->getJson('/api/v1/restaurants/987654321'.$suffix)->assertNotFound();
            $this->assertSame(['code', 'message', 'errors'], array_keys($response->json()));
            $this->assertSame('not_found', $response->json('code'));
            $this->assertIsObject(json_decode($response->getContent())->errors);
        }
    }

    #[DataProvider('invalidIds')]
    public function test_malformed_and_out_of_signed_bigint_ids_are_rejected_before_any_catalog_lookup(string $id): void
    {
        $lookups = 0;
        DB::connection()->beforeExecuting(function (string $sql) use (&$lookups): void {
            if (str_contains(strtolower($sql), 'restaurants')) {
                $lookups++;
                throw new \LogicException('Unexpected catalog lookup.');
            }
        });
        foreach (['', '/menu'] as $suffix) {
            $response = $this->getJson('/api/v1/restaurants/'.rawurlencode($id).$suffix)->assertNotFound()
                ->assertJsonPath('code', 'not_found');
            $this->assertIsObject(json_decode($response->getContent())->errors);
        }
        $this->assertSame(0, $lookups);
    }

    public static function invalidIds(): array
    {
        return [
            'text' => ['not-an-id'], 'zero' => ['0'], 'all zeroes' => ['0000'], 'negative' => ['-1'],
            'plus' => ['+1'], 'decimal' => ['1.0'], 'exponent' => ['1e2'],
            'overflow' => ['9223372036854775808'], 'huge' => [str_repeat('9', 200)],
            'zero-prefixed overflow' => ['0009223372036854775808'],
        ];
    }

    public function test_signed_bigint_maximum_and_leading_zeroes_are_safe_valid_ids(): void
    {
        $maximum = '9223372036854775807';
        $restaurant = $this->restaurantFixture(['id' => $maximum]);
        foreach ([$maximum, '000'.$maximum] as $id) {
            $response = $this->getJson('/api/v1/restaurants/'.$id)->assertOk();
            $this->assertRestaurantPayload($response->json('data'), $restaurant);
            $this->getJson('/api/v1/restaurants/'.$id.'/menu')->assertOk()->assertExactJson(['data' => []]);
        }
    }

    public function test_guest_and_invalid_bearer_credentials_do_not_gate_catalog_access(): void
    {
        $restaurant = $this->restaurantFixture();
        foreach ([null, 'invalid-public-fixture', '9223372036854775808|x'] as $bearer) {
            $headers = $bearer === null ? [] : ['Authorization' => 'Bearer '.$bearer];
            $this->getJson('/api/v1/restaurants/'.$restaurant->id, $headers)->assertOk();
            $this->getJson('/api/v1/restaurants/'.$restaurant->id.'/menu', $headers)->assertOk();
        }
    }

    public function test_query_count_does_not_grow_with_categories_items_translations_or_discounts(): void
    {
        $restaurant = $this->restaurantFixture();
        $item = $this->itemFixture($this->categoryFixture($restaurant));
        $this->discountFixture($restaurant, $item);
        $queries = 0;
        DB::listen(function (QueryExecuted $query) use (&$queries): void {
            if (str_starts_with(strtolower(ltrim($query->sql)), 'select')) {
                $queries++;
            }
        });
        $this->getJson('/api/v1/restaurants/'.$restaurant->id.'/menu')->assertOk();
        $smallMenu = $queries;
        $queries = 0;
        $this->getJson('/api/v1/restaurants/'.$restaurant->id)->assertOk();
        $smallDetail = $queries;
        for ($categoryNumber = 0; $categoryNumber < 4; $categoryNumber++) {
            $category = $this->categoryFixture($restaurant);
            for ($itemNumber = 0; $itemNumber < 4; $itemNumber++) {
                $this->discountFixture($restaurant, $this->itemFixture($category));
            }
        }
        $queries = 0;
        $this->getJson('/api/v1/restaurants/'.$restaurant->id.'/menu')->assertOk()->assertJsonCount(5, 'data');
        $this->assertSame($smallMenu, $queries);
        // Active venue, categories, category translations, items, item translations, discounts.
        $this->assertSame(6, $queries);
        $queries = 0;
        $this->getJson('/api/v1/restaurants/'.$restaurant->id)->assertOk();
        $this->assertSame($smallDetail, $queries);
        $this->assertTrue($queries > 0 && $queries <= 3);
    }
}
