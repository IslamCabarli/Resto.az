<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Relations\BelongsTo;

class MenuItemTranslation extends Translation
{
    protected $primaryKey = 'item_id';

    protected $fillable = ['item_id', 'locale', 'name', 'description'];

    protected function casts(): array
    {
        return ['item_id' => 'integer'];
    }

    public function item(): BelongsTo
    {
        return $this->belongsTo(MenuItem::class, 'item_id');
    }
}
