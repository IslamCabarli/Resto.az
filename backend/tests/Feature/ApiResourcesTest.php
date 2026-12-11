<?php

namespace Tests\Feature;

use App\Http\Resources\ApiResource;
use App\Http\Resources\ApiResourceCollection;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;
use Tests\TestCase;

class ApiResourcesTest extends TestCase
{
    use RefreshDatabase;

    public function test_single_resource_wraps_explicit_fields_and_never_serializes_private_model_attributes(): void
    {
        $model = $this->model(1, 3500);
        // Even visible sensitive attributes must not appear in the API resource.
        $model->makeVisible(['password', 'remember_token']);
        Route::get('api/v1/_test/resources/single', fn () => new ApiFixtureResource($model));

        $this->get('/api/v1/_test/resources/single')
            ->assertOk()->assertExactJson(['data' => ['id' => 1, 'price_minor' => 3500]])
            ->assertJsonMissingPath('data.password')->assertJsonMissingPath('data.phone')
            ->assertJsonMissingPath('data.remember_token')->assertJsonMissingPath('data.email')
            ->assertJsonMissingPath('data.role');
    }

    public function test_a_resource_without_an_explicit_field_mapping_fails_closed(): void
    {
        $model = $this->model(1, 3500);
        Route::get('api/v1/_test/resources/unmapped', fn () => new ApiFixtureUnmappedResource($model));

        $response = $this->get('/api/v1/_test/resources/unmapped');

        $response->assertStatus(500)->assertJsonPath('code', 'server_error');
        $this->assertStringNotContainsString('private-password-hash', $response->getContent());
        $this->assertStringNotContainsString('+994501112233', $response->getContent());
    }

    public function test_single_empty_resource_is_still_wrapped(): void
    {
        Route::get('api/v1/_test/resources/empty-single', fn () => new ApiFixturePayloadResource([]));

        $this->get('/api/v1/_test/resources/empty-single')
            ->assertOk()->assertExactJson(['data' => []]);
    }

    public function test_wrapping_does_not_discard_a_resources_own_data_field(): void
    {
        Route::get('api/v1/_test/resources/data-field', fn () => new ApiFixturePayloadResource([
            'data' => ['price_minor' => 3500],
        ]));

        $this->get('/api/v1/_test/resources/data-field')
            ->assertOk()->assertExactJson(['data' => ['data' => ['price_minor' => 3500]]]);
    }

    public function test_non_paginated_collection_uses_the_own_collection_helper_and_preserves_integer_minor_values(): void
    {
        $models = collect([$this->model(1, 0), $this->model(2, 1), $this->model(3, 9999999999)]);
        $resource = ApiFixtureResource::collection($models);
        $this->assertInstanceOf(ApiResourceCollection::class, $resource);
        Route::get('api/v1/_test/resources/collection', fn () => $resource);

        $response = $this->get('/api/v1/_test/resources/collection');

        $response->assertOk()->assertExactJson(['data' => [
            ['id' => 1, 'price_minor' => 0],
            ['id' => 2, 'price_minor' => 1],
            ['id' => 3, 'price_minor' => 9999999999],
        ]])->assertJsonMissingPath('meta')->assertJsonMissingPath('links');
        $this->assertIsInt($response->json('data.0.price_minor'));
        $this->assertIsInt($response->json('data.1.price_minor'));
        $this->assertIsInt($response->json('data.2.price_minor'));
    }

    public function test_plain_array_collections_also_transform_only_explicit_fields(): void
    {
        Route::get('api/v1/_test/resources/array', fn () => ApiFixtureResource::collection([
            ['id' => 1, 'price_minor' => 3500, 'password' => 'must-not-leak'],
            ['id' => 2, 'price_minor' => 0, 'phone' => '+994501112233'],
        ]));

        $this->get('/api/v1/_test/resources/array')->assertOk()->assertExactJson(['data' => [
            ['id' => 1, 'price_minor' => 3500],
            ['id' => 2, 'price_minor' => 0],
        ]]);
    }

    public function test_empty_non_paginated_collection_is_a_data_array_without_pagination_metadata(): void
    {
        Route::get('api/v1/_test/resources/empty', fn () => ApiFixtureResource::collection(collect()));

        $this->get('/api/v1/_test/resources/empty')->assertOk()->assertExactJson(['data' => []]);
    }

    public function test_nested_non_paginated_collections_remain_arrays_instead_of_adding_nested_data_wrappers(): void
    {
        $models = collect([$this->model(1, 3500), $this->model(2, 0)]);
        Route::get('api/v1/_test/resources/nested', fn () => new ApiFixtureNestedResource($models));

        $this->get('/api/v1/_test/resources/nested')->assertOk()->assertExactJson(['data' => [
            'items' => [
                ['id' => 1, 'price_minor' => 3500],
                ['id' => 2, 'price_minor' => 0],
            ],
        ]]);
    }

    public function test_length_aware_pagination_has_only_contract_meta_and_uses_the_total_before_slicing(): void
    {
        $users = User::factory()->count(5)->create();
        Route::get('api/v1/_test/resources/page', function () {
            $paginator = User::query()->orderBy('id')->paginate(2, ['*'], 'page', 2);
            $paginator->getCollection()->each(fn (User $user) => $user->setAttribute('price_minor', 3500));

            return ApiFixtureResource::collection($paginator);
        });

        $this->get('/api/v1/_test/resources/page')->assertOk()->assertExactJson([
            'data' => [
                ['id' => $users[2]->id, 'price_minor' => 3500],
                ['id' => $users[3]->id, 'price_minor' => 3500],
            ],
            'meta' => ['page' => 2, 'per_page' => 2, 'total' => 5],
        ])->assertJsonMissingPath('links')->assertJsonMissingPath('meta.current_page');
    }

    public function test_page_past_the_end_keeps_the_original_total_and_empty_data(): void
    {
        User::factory()->count(5)->create();
        Route::get('api/v1/_test/resources/empty-page', fn () => ApiFixtureResource::collection(
            User::query()->orderBy('id')->paginate(2, ['*'], 'page', 4),
        ));

        $this->get('/api/v1/_test/resources/empty-page')->assertOk()->assertExactJson([
            'data' => [],
            'meta' => ['page' => 4, 'per_page' => 2, 'total' => 5],
        ]);
    }

    public function test_empty_database_pagination_has_zero_total_and_empty_data(): void
    {
        Route::get('api/v1/_test/resources/no-results', fn () => ApiFixtureResource::collection(
            User::query()->orderBy('id')->paginate(2, ['*'], 'page', 1),
        ));

        $this->get('/api/v1/_test/resources/no-results')->assertOk()->assertExactJson([
            'data' => [],
            'meta' => ['page' => 1, 'per_page' => 2, 'total' => 0],
        ]);
    }

    private function model(int $id, int $priceMinor): User
    {
        return (new User)->setRawAttributes([
            'id' => $id,
            'price_minor' => $priceMinor,
            'phone' => '+994501112233',
            'email' => 'private@example.test',
            'password' => 'private-password-hash',
            'remember_token' => 'private-token',
            'role' => 'admin',
        ]);
    }
}

// These fields and routes exercise the generic base only, not future endpoints.
class ApiFixtureResource extends ApiResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this['id'],
            'price_minor' => $this['price_minor'],
        ];
    }
}

class ApiFixtureUnmappedResource extends ApiResource {}

class ApiFixturePayloadResource extends ApiResource
{
    public function toArray(Request $request): array
    {
        return $this->resource;
    }
}

class ApiFixtureNestedResource extends ApiResource
{
    public function toArray(Request $request): array
    {
        return ['items' => ApiFixtureResource::collection($this->resource)];
    }
}
