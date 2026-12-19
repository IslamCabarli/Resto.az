<?php

namespace App\Http\Controllers;

use App\Http\Requests\ReviewListRequest;
use App\Http\Requests\SearchRestaurantsRequest;
use App\Http\Resources\ApiResourceCollection;
use App\Http\Resources\MenuCategoryResource;
use App\Http\Resources\RestaurantResource;
use App\Http\Resources\ReviewResource;
use App\Services\Restaurants\RestaurantCatalog;
use App\Services\Restaurants\RestaurantSearch;
use App\Support\ApiLocale;

class RestaurantController extends Controller
{
    public function index(SearchRestaurantsRequest $request, RestaurantSearch $search): ApiResourceCollection
    {
        return RestaurantResource::collection($search->paginate($request->validated(), ApiLocale::resolve($request)));
    }

    public function show(RestaurantCatalog $catalog, string $restaurantId): RestaurantResource
    {
        return new RestaurantResource($catalog->find($restaurantId));
    }

    public function reviews(ReviewListRequest $request, RestaurantCatalog $catalog, string $restaurantId): ApiResourceCollection
    {
        return ReviewResource::collection($catalog->reviews(
            $restaurantId, (int) $request->validated('page', 1), ReviewListRequest::PER_PAGE,
        ));
    }

    public function menu(RestaurantCatalog $catalog, string $restaurantId): ApiResourceCollection
    {
        return MenuCategoryResource::collection($catalog->menu($restaurantId));
    }
}
