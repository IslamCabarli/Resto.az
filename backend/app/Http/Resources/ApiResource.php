<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use LogicException;

abstract class ApiResource extends JsonResource
{
    public static $wrap = 'data';

    public static bool $forceWrapping = true;

    public function toArray(Request $request): array
    {
        // Fail closed rather than inherit JsonResource's automatic model dump.
        throw new LogicException('API resources must explicitly select their public fields.');
    }

    protected static function newCollection($resource): ApiResourceCollection
    {
        return new ApiResourceCollection($resource, static::class);
    }
}
