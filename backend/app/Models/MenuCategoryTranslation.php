<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Relations\BelongsTo;

class MenuCategoryTranslation extends Translation
{
    protected $primaryKey = 'category_id';

    protected $fillable = ['category_id', 'locale', 'name'];

    protected function casts(): array
    {
        return ['category_id' => 'integer'];
    }

    public function category(): BelongsTo
    {
        return $this->belongsTo(MenuCategory::class, 'category_id');
    }
}
