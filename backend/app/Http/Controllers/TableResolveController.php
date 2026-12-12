<?php

namespace App\Http\Controllers;

use App\Http\Requests\ResolveTableRequest;
use App\Http\Resources\ResolvedTableResource;
use App\Services\Restaurants\RestaurantCatalog;
use Illuminate\Http\JsonResponse;

class TableResolveController extends Controller
{
    public function __invoke(ResolveTableRequest $request, RestaurantCatalog $catalog): JsonResponse
    {
        return (new ResolvedTableResource($catalog->resolveTable($request->validated('token'))))
            ->response()->header('Cache-Control', 'no-store');
    }
}
