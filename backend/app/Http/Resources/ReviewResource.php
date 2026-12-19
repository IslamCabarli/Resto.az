<?php

namespace App\Http\Resources;

use Carbon\CarbonImmutable;
use Illuminate\Http\Request;

final class ReviewResource extends ApiResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => (int) $this->id,
            'user_name' => (string) $this->user_name,
            'rating' => (int) $this->rating,
            'text' => $this->text,
            'created_at' => CarbonImmutable::parse($this->created_at)->toIso8601String(),
        ];
    }
}
