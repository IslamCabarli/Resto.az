<?php

namespace App\Models;

use App\Enums\RestaurantStatus;
use Database\Factories\RestaurantFactory;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Restaurant extends Model
{
    /** @use HasFactory<RestaurantFactory> */
    use HasFactory;

    protected $fillable = ['slug', 'status', 'lat', 'lng', 'phone', 'cover_image_url', 'avg_price_per_person_minor', 'rating', 'reviews_count'];

    protected $hidden = ['location'];

    protected function casts(): array
    {
        return [
            'id' => 'integer',
            'status' => RestaurantStatus::class,
            'lat' => 'float',
            'lng' => 'float',
            'avg_price_per_person_minor' => 'integer',
            'rating' => 'decimal:2',
            'reviews_count' => 'integer',
        ];
    }

    public function translations(): HasMany
    {
        return $this->hasMany(RestaurantTranslation::class);
    }

    public function cuisines(): BelongsToMany
    {
        return $this->belongsToMany(Cuisine::class);
    }

    public function menuCategories(): HasMany
    {
        return $this->hasMany(MenuCategory::class);
    }

    public function tables(): HasMany
    {
        return $this->hasMany(DiningTable::class);
    }

    public function staffUsers(): BelongsToMany
    {
        return $this->belongsToMany(User::class, 'restaurant_staff')
            ->using(RestaurantStaff::class)->withPivot('role');
    }

    public function discounts(): HasMany
    {
        return $this->hasMany(Discount::class);
    }

    public function scopeActive(Builder $query): Builder
    {
        return $query->where('status', RestaurantStatus::Active->value);
    }
}
