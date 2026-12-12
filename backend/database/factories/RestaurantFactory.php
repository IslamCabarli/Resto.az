<?php

namespace Database\Factories;

use App\Enums\RestaurantStatus;
use App\Models\Restaurant;
use Illuminate\Database\Eloquent\Factories\Factory;

/** @extends Factory<Restaurant> */
class RestaurantFactory extends Factory
{
    protected $model = Restaurant::class;

    public function definition(): array
    {
        return [
            'slug' => fake()->unique()->slug(3),
            'status' => RestaurantStatus::Active,
            'lat' => fake()->latitude(40.35, 40.45),
            'lng' => fake()->longitude(49.80, 49.95),
            'phone' => '+994500000000',
            'cover_image_url' => null,
            'avg_price_per_person_minor' => 0,
            'rating' => 0,
            'reviews_count' => 0,
        ];
    }
}
