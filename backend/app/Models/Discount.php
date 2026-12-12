<?php

namespace App\Models;

use Carbon\CarbonInterface;
use Database\Factories\DiscountFactory;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Discount extends Model
{
    /** @use HasFactory<DiscountFactory> */
    use HasFactory;

    public $timestamps = false;

    protected $fillable = ['restaurant_id', 'menu_item_id', 'percent', 'starts_at', 'ends_at'];

    protected function casts(): array
    {
        return [
            'id' => 'integer',
            'restaurant_id' => 'integer',
            'menu_item_id' => 'integer',
            'percent' => 'integer',
            'starts_at' => 'datetime',
            'ends_at' => 'datetime',
        ];
    }

    public function restaurant(): BelongsTo
    {
        return $this->belongsTo(Restaurant::class);
    }

    public function menuItem(): BelongsTo
    {
        return $this->belongsTo(MenuItem::class);
    }

    public function scopeActive(Builder $query, CarbonInterface $at): Builder
    {
        return $query->where('starts_at', '<=', $at)->where('ends_at', '>=', $at);
    }
}
