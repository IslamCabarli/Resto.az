<?php

namespace Tests\Feature;

use App\Models\Cuisine;
use Carbon\CarbonImmutable;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\Support\RestaurantFixtures;
use Tests\TestCase;

class RestaurantSearchTest extends TestCase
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

    private function ids(array $query = [], string $locale = 'az'): array
    {
        $response = $this->getJson('/api/v1/restaurants?'.http_build_query($query), ['Accept-Language' => $locale]);
        $response->assertOk()->assertHeader('Content-Language', $locale);
        $this->assertSame(['data', 'meta'], array_keys($response->json()));
        $this->assertSame(['page', 'per_page', 'total'], array_keys($response->json('meta')));

        return array_column($response->json('data'), 'id');
    }

    public function test_public_list_has_no_private_fields_and_only_reads_query_parameters(): void
    {
        $restaurant = $this->restaurantFixture();
        $this->restaurantFixture(['status' => 'draft']);
        $this->restaurantFixture(['status' => 'suspended']);
        $response = $this->json('GET', '/api/v1/restaurants', ['page' => 3, 'lat' => 20, 'q' => 'absent'], [
            'Authorization' => 'Bearer invalid', 'Accept-Language' => 'ru',
        ])->assertOk();
        $this->assertSame(['page' => 1, 'per_page' => 20, 'total' => 1], $response->json('meta'));
        $this->assertRestaurantPayload($response->json('data.0'), $restaurant, 'ru');
        $this->assertSame([$restaurant->id], $this->ids());
    }

    public function test_search_uses_display_locale_and_fallback_and_literal_characters_without_duplicates(): void
    {
        $r = $this->restaurantFixture();
        $category = $this->categoryFixture($r);
        $one = $this->itemFixture($category);
        $this->itemFixture($category);
        $this->restaurantFixture();
        $this->itemFixture($this->categoryFixture($this->restaurantFixture(['status' => 'suspended'])));
        DB::table('restaurant_translations')->where('restaurant_id', $r->id)->where('locale', 'az')->update(['name' => 'Tea 50%_!\\House']);
        DB::table('menu_item_translations')->where('item_id', $one->id)->where('locale', 'az')->update(['name' => 'Mint tea']);
        foreach (['tea', '%', '_', '!', '\\', 'TEA 50', 'mint', 'item'] as $q) {
            $this->assertSame([$r->id], $this->ids(['q' => $q]));
        }
        $this->assertSame([], $this->ids(['q' => 'description']));
        $this->assertSame([], $this->ids(['q' => 'tea'], 'en'));
        $this->assertSame([$r->id], $this->ids(['q' => 'ITEM RU'], 'ru'));
        DB::table('restaurant_translations')->where('locale', 'en')->delete();
        DB::table('menu_item_translations')->where('locale', 'en')->delete();
        $this->assertSame([$r->id], $this->ids(['q' => 'house'], 'en'));
        $this->assertSame([$r->id], $this->ids(['q' => 'mint'], 'en'));
    }

    public function test_inclusive_budget_exact_cuisine_discount_validity_and_combination(): void
    {
        $at = CarbonImmutable::parse('2026-12-19 12:00:00 UTC');
        $this->travelTo($at);
        $a = $this->restaurantFixture();
        $b = $this->restaurantFixture();
        $i = $this->itemFixture($this->categoryFixture($a), ['price_minor' => 2000]);
        $j = $this->itemFixture($this->categoryFixture($b), ['price_minor' => 3000]);
        $this->discountFixture($a, $i, 15, $at->subHour(), $at);
        $this->discountFixture($b, $j, 20, $at->subHour(), $at->subSecond());
        $this->discountFixture($b, $i);
        foreach (['local', 'grill'] as $code) {
            $a->cuisines()->attach(Cuisine::factory()->create(['code' => $code]));
        }
        $this->assertSame([$a->id], $this->ids(['cuisine' => 'grill']));
        $this->assertSame([], $this->ids(['cuisine' => 'gr']));
        $this->assertSame([$a->id], $this->ids(['max_budget_minor' => '002000']));
        $this->assertSame([$b->id], $this->ids(['min_budget_minor' => 3000]));
        foreach (['true', '1'] as $value) {
            $this->assertSame([$a->id], $this->ids(['has_discount' => $value]));
        }
        foreach (['false', '0'] as $value) {
            $this->assertSame([$b->id], $this->ids(['has_discount' => $value]));
        }
        $query = ['q' => 'item', 'min_budget_minor' => 2000, 'max_budget_minor' => 2000, 'cuisine' => 'local', 'has_discount' => 'true', 'sort' => 'rating'];
        $this->assertSame([$a->id], $this->ids($query));
        $this->travelTo($at->addMicrosecond());
        $this->assertSame([], $this->ids($query));
        $this->travelBack();
    }

    public function test_stable_sorts_filtered_totals_and_disjoint_pages_without_query_growth(): void
    {
        $a = $this->restaurantFixture(['rating' => 3, 'avg_price_per_person_minor' => 100]);
        DB::enableQueryLog();
        $this->ids(['q' => 'Restaurant']);
        $queries = count(DB::getQueryLog());
        $b = $this->restaurantFixture(['rating' => 5, 'avg_price_per_person_minor' => 200]);
        $c = $this->restaurantFixture(['rating' => 5, 'avg_price_per_person_minor' => 100]);
        $this->restaurantFixture(['status' => 'draft']);
        DB::flushQueryLog();
        $this->assertSame([$a->id, $b->id, $c->id], $this->ids(['q' => 'Restaurant']));
        $this->assertSame($queries, count(DB::getQueryLog()));
        $this->assertSame(4, $queries); // Count, page, translations and cuisines.
        DB::disableQueryLog();
        $this->assertSame([$b->id, $c->id, $a->id], $this->ids(['sort' => 'rating']));
        $this->assertSame([$a->id, $c->id, $b->id], $this->ids(['sort' => 'price_asc']));
        $this->assertSame([$b->id, $a->id, $c->id], $this->ids(['sort' => 'price_desc']));
        $this->assertSame([$a->id, $b->id, $c->id], $this->ids(['sort' => 'distance', 'per_page' => 50]));
        foreach ([1 => [$a->id], 2 => [$c->id], 3 => []] as $page => $expected) {
            $response = $this->getJson('/api/v1/restaurants?max_budget_minor=100&per_page=1&page='.$page)->assertOk();
            $this->assertSame($expected, array_column($response->json('data'), 'id'));
            $this->assertSame(['page' => $page, 'per_page' => 1, 'total' => 2], $response->json('meta'));
        }
    }

    #[DataProvider('invalidQueries')]
    public function test_invalid_filters_return_localized_object_errors(string $query): void
    {
        $response = $this->getJson('/api/v1/restaurants?'.$query, ['Accept-Language' => 'ru'])
            ->assertUnprocessable()->assertJsonPath('code', 'validation_failed')->assertHeader('Content-Language', 'ru');
        $this->assertIsObject(json_decode($response->getContent())->errors);
        $this->assertNotEmpty($response->json('errors'));
    }

    public static function invalidQueries(): iterable
    {
        foreach (['q[]=abc', 'q=ab%00c', 'q='.str_repeat('a', 256), 'cuisine[]=a', 'cuisine='.str_repeat('b', 256),
            'min_budget_minor=-1', 'max_budget_minor=1.5', 'min_budget_minor=1e3', 'min_budget_minor=5&max_budget_minor=4',
            'max_budget_minor=9223372036854775808', 'has_discount=yes', 'has_discount[]=1', 'lat=0', 'lng=0', 'radius_m=0',
            'lat=-91&lng=0', 'lat=0&lng=181', 'lat=NaN&lng=0', 'lat=1e999&lng=0', 'lat=0&lng=0&radius_m=-1',
            'lat=0&lng=0&radius_m=1.2', 'page=0', 'per_page=51', 'per_page=0', 'page=9223372036854775807&per_page=2',
            'sort=unknown', 'page[]=1', 'sort[]=rating', 'max_budget_minor=', 'page='.str_repeat('9', 200)] as $query) {
            yield [$query];
        }
    }
}
