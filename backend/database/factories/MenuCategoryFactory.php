<?php

namespace Database\Factories;

use App\Enums\MenuCategoryKind;
use App\Models\MenuCategory;
use App\Models\Restaurant;
use Illuminate\Database\Eloquent\Factories\Factory;

/** @extends Factory<MenuCategory> */
class MenuCategoryFactory extends Factory
{
    protected $model = MenuCategory::class;

    public function definition(): array
    {
        return [
            'restaurant_id' => Restaurant::factory(),
            'kind' => MenuCategoryKind::Main,
            'sort' => 0,
        ];
    }
}
