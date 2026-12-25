<?php

namespace App\Services\Restaurants;

use App\Models\Order;
use App\Models\Restaurant;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Gate;
use Illuminate\Validation\ValidationException;
use stdClass;

final class CreateReview
{
    public function execute(User $user, string $restaurantId, array $input): stdClass
    {
        return DB::transaction(function () use ($user, $restaurantId, $input): stdClass {
            $user = $user->lockProfile();
            // Compare the decimal path to the owned order before using any path value in SQL.
            $order = Order::query()->where('user_id', $user->id)->lockForUpdate()->find($input['order_id']);
            if (! $order || ! ctype_digit($restaurantId) || ltrim($restaurantId, '0') !== (string) $order->restaurant_id
                || ! Gate::forUser($user)->allows('review', $order)) {
                $this->invalidOrder();
            }

            // Lock the venue before insertion so concurrent reviews for distinct orders
            // serialize the aggregate read and write. The order lock serializes duplicates.
            $venue = Restaurant::query()->active()->lockForUpdate()->find($order->restaurant_id);
            if (! $venue || DB::table('reviews')->where('order_id', $order->id)->exists()) {
                $this->invalidOrder();
            }

            $review = [
                'order_id' => $order->id,
                'restaurant_id' => $venue->id,
                'user_id' => $user->id,
                'rating' => $input['rating'],
                'text' => $input['text'] ?? null,
                'created_at' => now(),
            ];
            $id = DB::table('reviews')->insertGetId($review);
            $totals = DB::table('reviews')->where('restaurant_id', $venue->id)
                ->selectRaw('COUNT(*) AS reviews_count, ROUND(AVG(rating), 2) AS rating')->first();
            $venue->update(['rating' => $totals->rating, 'reviews_count' => $totals->reviews_count]);

            return (object) ['id' => $id, 'user_name' => $user->name, ...$review];
        }, 3);
    }

    private function invalidOrder(): never
    {
        // Do not reveal whether a foreign order exists or has been reviewed.
        throw ValidationException::withMessages(['order_id' => [__('api.validation_failed')]]);
    }
}
