<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Relations\BelongsTo;

class RestaurantTranslation extends Translation
{
    protected $primaryKey = 'restaurant_id';

    protected $fillable = ['restaurant_id', 'locale', 'name', 'description', 'address'];

    protected function casts(): array
    {
        return ['restaurant_id' => 'integer'];
    }

    public function restaurant(): BelongsTo
    {
        return $this->belongsTo(Restaurant::class, 'restaurant_id');
    }
}
