<?php

namespace Tests\Feature;

use App\Enums\RestaurantStatus;
use App\Models\DiningTable;
use App\Models\Restaurant;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

class RestaurantContractTest extends TestCase
{
    use RefreshDatabase;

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
        $this->assertSame('sqlite', DB::connection()->getDriverName());
        $this->assertSame(':memory:', config('database.connections.sqlite.database'));
        $this->assertSame('array', config('cache.default'));
    }

    public function test_detail_emits_exact_public_contract_keys_and_explicit_null_cover(): void
    {
        $restaurant = $this->restaurantWithoutCover();
        $response = $this->getJson('/api/v1/restaurants/'.$restaurant->id, ['Accept-Language' => 'az'])
            ->assertOk()->assertJsonPath('data.id', $restaurant->id)
            ->assertJsonPath('data.name', 'Contract restaurant')
            ->assertJsonPath('data.cover_image_url', null)
            ->assertJsonPath('data.distance_m', null)
            ->assertJsonPath('data.avg_price_per_person_minor', 2500);

        $this->assertSame(['data'], array_keys($response->json()));
        $this->assertEqualsCanonicalizing($this->publicKeys(), array_keys($response->json('data')));
        $this->assertArrayHasKey('cover_image_url', $response->json('data'));
        $this->assertIsInt($response->json('data.avg_price_per_person_minor'));
        $this->assertIsInt($response->json('data.reviews_count'));
        $this->assertIsBool($response->json('data.has_discounts'));
        $this->assertSame([], $response->json('data.cuisines'));
    }

    public function test_qr_resolution_reuses_the_same_nullable_restaurant_contract(): void
    {
        $restaurant = $this->restaurantWithoutCover();
        $table = DiningTable::factory()->create([
            'restaurant_id' => $restaurant->id,
            'number' => 6,
            'qr_token' => 't05-contract-synthetic-qr',
        ]);
        $response = $this->getJson('/api/v1/tables/resolve?token='.urlencode($table->qr_token), ['Accept-Language' => 'az'])
            ->assertOk()->assertJsonPath('data.restaurant.id', $restaurant->id)
            ->assertJsonPath('data.restaurant.cover_image_url', null)
            ->assertJsonPath('data.table', ['id' => $table->id, 'number' => 6]);

        $this->assertSame(['data'], array_keys($response->json()));
        $this->assertEqualsCanonicalizing(['restaurant', 'table'], array_keys($response->json('data')));
        $this->assertEqualsCanonicalizing($this->publicKeys(), array_keys($response->json('data.restaurant')));
        $this->assertArrayHasKey('cover_image_url', $response->json('data.restaurant'));
    }

    public function test_unknown_255_character_qr_token_is_valid_input_and_returns_not_found(): void
    {
        $response = $this->getJson('/api/v1/tables/resolve?token='.str_repeat('x', 255))
            ->assertNotFound()->assertJsonPath('code', 'not_found');
        $this->assertIsObject(json_decode($response->getContent(), false, 512, JSON_THROW_ON_ERROR)->errors);
    }

    public function test_256_character_qr_token_returns_documented_object_validation_error(): void
    {
        $response = $this->getJson('/api/v1/tables/resolve?token='.str_repeat('x', 256))
            ->assertUnprocessable()->assertJsonPath('code', 'validation_failed')
            ->assertJsonStructure(['errors' => ['token']]);
        $this->assertIsObject(json_decode($response->getContent(), false, 512, JSON_THROW_ON_ERROR)->errors);
    }

    private function restaurantWithoutCover(): Restaurant
    {
        $restaurant = Restaurant::factory()->create([
            'status' => RestaurantStatus::Active,
            'cover_image_url' => null,
            'avg_price_per_person_minor' => 2500,
        ]);
        DB::table('restaurant_translations')->updateOrInsert([
            'restaurant_id' => $restaurant->id,
            'locale' => 'az',
        ], [
            'name' => 'Contract restaurant',
            'description' => 'Synthetic contract fixture',
            'address' => 'Synthetic Baku address',
        ]);

        return $restaurant;
    }

    /** @return list<string> */
    private function publicKeys(): array
    {
        return [
            'id', 'slug', 'name', 'description', 'address', 'phone', 'lat', 'lng', 'cuisines',
            'avg_price_per_person_minor', 'rating', 'reviews_count', 'has_discounts', 'cover_image_url', 'distance_m',
        ];
    }
}
