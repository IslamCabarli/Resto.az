<?php

namespace App\Http\Resources\Concerns;

use App\Support\ApiLocale;
use Illuminate\Http\Request;

trait ResolvesCatalogTranslations
{
    private function translated(string $field, Request $request): string
    {
        $translations = $this->resource->getRelation('translations');
        $preferred = $translations->firstWhere('locale', ApiLocale::resolve($request));
        $fallback = $translations->firstWhere('locale', ApiLocale::DEFAULT);

        return (string) ($preferred?->getAttribute($field) ?? $fallback?->getAttribute($field) ?? '');
    }
}
