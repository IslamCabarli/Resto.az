<?php

namespace App\Http\Resources;

use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use LogicException;

final class ApiResourceCollection extends AnonymousResourceCollection
{
    public static $wrap = 'data';

    public static bool $forceWrapping = true;

    public function paginationInformation(Request $request, array $paginated, array $default): array
    {
        if (! $this->resource instanceof LengthAwarePaginator) {
            throw new LogicException('API pagination requires a length-aware paginator.');
        }

        return [
            'meta' => [
                'page' => $this->resource->currentPage(),
                'per_page' => $this->resource->perPage(),
                'total' => $this->resource->total(),
            ],
        ];
    }
}
