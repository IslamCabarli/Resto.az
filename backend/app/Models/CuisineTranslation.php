<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Relations\BelongsTo;

class CuisineTranslation extends Translation
{
    protected $primaryKey = 'cuisine_id';

    protected $fillable = ['cuisine_id', 'locale', 'name'];

    protected function casts(): array
    {
        return ['cuisine_id' => 'integer'];
    }

    public function cuisine(): BelongsTo
    {
        return $this->belongsTo(Cuisine::class, 'cuisine_id');
    }
}
