<?php

namespace App\Models;

use Database\Factories\MenuItemFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class MenuItem extends Model
{
    /** @use HasFactory<MenuItemFactory> */
    use HasFactory;

    public $timestamps = false;

    protected $fillable = ['category_id', 'price_minor', 'is_available', 'image_url', 'sort'];

    protected function casts(): array
    {
        return ['id' => 'integer', 'category_id' => 'integer', 'price_minor' => 'integer', 'is_available' => 'boolean', 'is_archived' => 'boolean', 'version' => 'integer', 'sort' => 'integer'];
    }

    public function category(): BelongsTo
    {
        return $this->belongsTo(MenuCategory::class, 'category_id');
    }

    public function translations(): HasMany
    {
        return $this->hasMany(MenuItemTranslation::class, 'item_id');
    }

    public function discounts(): HasMany
    {
        return $this->hasMany(Discount::class);
    }
}
