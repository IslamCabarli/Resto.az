<?php

namespace Database\Factories;

use App\Models\Cuisine;
use Illuminate\Database\Eloquent\Factories\Factory;

/** @extends Factory<Cuisine> */
class CuisineFactory extends Factory
{
    protected $model = Cuisine::class;

    public function definition(): array
    {
        return ['code' => fake()->unique()->slug(2)];
    }
}
