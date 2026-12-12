<?php

namespace App\Models;

use Database\Factories\CuisineFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Cuisine extends Model
{
    /** @use HasFactory<CuisineFactory> */
    use HasFactory;

    public $timestamps = false;

    protected $fillable = ['code'];

    protected function casts(): array
    {
        return ['id' => 'integer'];
    }

    public function translations(): HasMany
    {
        return $this->hasMany(CuisineTranslation::class);
    }

    public function restaurants(): BelongsToMany
    {
        return $this->belongsToMany(Restaurant::class);
    }
}
