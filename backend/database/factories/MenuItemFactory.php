<?php

namespace Database\Factories;

use App\Models\MenuCategory;
use App\Models\MenuItem;
use Illuminate\Database\Eloquent\Factories\Factory;

/** @extends Factory<MenuItem> */
class MenuItemFactory extends Factory
{
    protected $model = MenuItem::class;

    public function definition(): array
    {
        return [
            'category_id' => MenuCategory::factory(),
            'price_minor' => fake()->numberBetween(100, 5000),
            'is_available' => true,
            'image_url' => null,
            'sort' => 0,
        ];
    }
}
