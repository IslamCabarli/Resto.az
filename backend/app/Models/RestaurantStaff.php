<?php

namespace App\Models;

use App\Enums\RestaurantStaffRole;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\Pivot;

class RestaurantStaff extends Pivot
{
    protected $table = 'restaurant_staff';

    public $timestamps = false;

    protected $fillable = ['restaurant_id', 'user_id', 'role'];

    public function __construct(array $attributes = [])
    {
        parent::__construct($attributes);

        $this->setPivotKeys('restaurant_id', 'user_id');
    }

    protected function casts(): array
    {
        return ['restaurant_id' => 'integer', 'user_id' => 'integer', 'role' => RestaurantStaffRole::class];
    }

    public function restaurant(): BelongsTo
    {
        return $this->belongsTo(Restaurant::class);
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
