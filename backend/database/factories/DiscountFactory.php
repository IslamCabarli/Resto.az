<?php

namespace Database\Factories;

use App\Models\Discount;
use App\Models\MenuItem;
use Illuminate\Database\Eloquent\Factories\Factory;

/** @extends Factory<Discount> */
class DiscountFactory extends Factory
{
    protected $model = Discount::class;

    public function definition(): array
    {
        return [
            'menu_item_id' => MenuItem::factory(),
            'restaurant_id' => fn (array $attributes) => MenuItem::query()
                ->findOrFail($attributes['menu_item_id'])->category->restaurant_id,
            'percent' => fake()->numberBetween(1, 90),
            'starts_at' => now()->subDay(),
            'ends_at' => now()->addDay(),
        ];
    }
}
