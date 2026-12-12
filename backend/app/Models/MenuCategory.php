<?php

namespace App\Models;

use App\Enums\MenuCategoryKind;
use Database\Factories\MenuCategoryFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class MenuCategory extends Model
{
    /** @use HasFactory<MenuCategoryFactory> */
    use HasFactory;

    public $timestamps = false;

    protected $fillable = ['restaurant_id', 'kind', 'sort'];

    protected function casts(): array
    {
        return ['id' => 'integer', 'restaurant_id' => 'integer', 'kind' => MenuCategoryKind::class, 'sort' => 'integer'];
    }

    public function restaurant(): BelongsTo
    {
        return $this->belongsTo(Restaurant::class);
    }

    public function translations(): HasMany
    {
        return $this->hasMany(MenuCategoryTranslation::class, 'category_id');
    }

    public function items(): HasMany
    {
        return $this->hasMany(MenuItem::class, 'category_id');
    }
}
