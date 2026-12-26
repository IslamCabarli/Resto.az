<?php

namespace App\Http\Controllers;

use App\Http\Requests\StaffMenuRequest;
use App\Http\Resources\StaffMenuItemResource;
use App\Http\Resources\StaffMenuResource;
use App\Services\Restaurants\StaffMenu;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Response;

final class StaffMenuController extends Controller
{
    public function index(StaffMenuRequest $request, StaffMenu $menu): JsonResponse
    {
        return (new StaffMenuResource($menu->read($request->user())))
            ->response()->header('Cache-Control', 'no-store');
    }

    public function store(StaffMenuRequest $request, StaffMenu $menu): JsonResponse
    {
        $item = $menu->create($request->user(), $request->validated());

        return (new StaffMenuItemResource($item))->response()->setStatusCode(201)->header('Cache-Control', 'no-store');
    }

    public function update(StaffMenuRequest $request, string $itemId, StaffMenu $menu): JsonResponse
    {
        $item = $menu->change($request->user(), $itemId, $request->validated(), $request->header('If-Match'));

        return (new StaffMenuItemResource($item))->response()->header('Cache-Control', 'no-store');
    }

    public function destroy(StaffMenuRequest $request, string $itemId, StaffMenu $menu): Response
    {
        $menu->archive($request->user(), $itemId, $request->header('If-Match'));

        return response()->noContent()->header('Cache-Control', 'no-store');
    }
}
