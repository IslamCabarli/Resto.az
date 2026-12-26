<?php

namespace App\Services\Orders;

use App\Enums\OrderStatus;
use App\Models\DiningTable;
use App\Models\MenuItem;
use App\Models\Order;
use App\Models\Restaurant;
use App\Models\User;
use App\Services\Restaurants\MenuPricing;
use App\Support\ApiLocale;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

final class CreateOrder
{
    public function __construct(private readonly MenuPricing $pricing) {}

    public function execute(User $user, array $input, string $locale, ?string $key = null): Order
    {
        return DB::transaction(function () use ($user, $input, $locale, $key): Order {
            // Serialize keyed writes by owner before reading the key or touching stock/coupons.
            $user->lockProfile(exclusive: $key !== null);
            if ($key !== null) {
                $prior = Order::query()->where('user_id', $user->id)->where('request_key', $key)->with('items')->first();
                if ($prior !== null) {
                    $this->assertReplay($prior, $input);

                    return $prior;
                }
            }
            $table = DiningTable::query()->select(['id', 'restaurant_id', 'number'])
                ->whereKey($input['table_id'])->sharedLock()->first();
            $restaurant = $table ? Restaurant::query()->active()->whereKey($table->restaurant_id)->sharedLock()->first() : null;
            if (! $restaurant) {
                $this->invalid('table_id');
            }

            // Lock in ID order, retaining the original line order and separate notes below.
            $ids = array_unique(array_column($input['items'], 'menu_item_id'));
            $items = MenuItem::query()->whereIntegerInRaw('id', $ids)->where('is_available', true)->where('is_archived', false)
                ->orderBy('id')->sharedLock()->with([
                    'category' => fn ($query) => $query->where('restaurant_id', $restaurant->id)->orderBy('id')->sharedLock(),
                    'translations' => fn ($query) => $query->whereIn('locale', [ApiLocale::DEFAULT, $locale])->sharedLock(),
                ])->get()->keyBy('id');
            if ($items->count() !== count($ids) || $items->contains(fn (MenuItem $item) => ! $item->category)) {
                throw ValidationException::withMessages(['items' => [__('api.items_unavailable')]]);
            }

            $coupon = null;
            if (isset($input['coupon_id'])) {
                $coupon = DB::table('coupons')->where('id', $input['coupon_id'])->where('user_id', $user->id)
                    ->where('status', 'active')->whereNull('used_order_id')->lockForUpdate()->first();
                if (! $coupon) {
                    $this->invalid('coupon_id');
                }
            }
            $at = CarbonImmutable::now();
            if ($coupon?->expires_at !== null && CarbonImmutable::parse($coupon->expires_at) <= $at) {
                $this->invalid('coupon_id');
            }
            $items->load(['discounts' => fn ($relation) => $this->pricing->activeDiscounts($relation->getQuery(), $at)
                ->where('restaurant_id', $restaurant->id)->sharedLock()]);

            $subtotal = $gross = 0;
            $lines = [];
            foreach ($input['items'] as $line) {
                $item = $items->get($line['menu_item_id']);
                $name = $item->translations->firstWhere('locale', $locale)?->name
                    ?? $item->translations->firstWhere('locale', ApiLocale::DEFAULT)?->name;
                if (! is_string($name) || trim($name) === '') {
                    $this->invalid('items');
                }
                $price = $item->price_minor;
                $quantity = $line['quantity'];
                if ($price > 0 && $quantity > intdiv(PHP_INT_MAX - $subtotal, $price)) {
                    $this->invalid('items');
                }
                $pricing = $this->pricing->forItem($item, $item->category, $restaurant, $at);
                $unit = $pricing['discounted_price_minor'] ?? $price;
                $subtotal += $price * $quantity;
                $gross += $unit * $quantity;
                $lines[] = [
                    'menu_item_id' => $item->id, 'name_snapshot' => $name, 'quantity' => $quantity,
                    'unit_price_minor' => $unit, 'note' => $line['note'] ?? null,
                ];
            }
            $deduction = min($gross, (int) ($coupon->amount_minor ?? 0));
            if ($coupon && $deduction === 0) {
                $this->invalid('coupon_id');
            }
            $order = new Order;
            if ($key !== null) {
                $order->request_key = $key;
            }
            $order->forceFill([
                'user_id' => $user->id, 'restaurant_id' => $restaurant->id,
                'table_id' => $table->id, 'table_number' => $table->number,
                'status' => OrderStatus::Created, 'created_at' => $at,
                'subtotal_minor' => $subtotal, 'discount_minor' => $subtotal - $gross,
                'coupon_id' => $coupon?->id, 'coupon_minor' => $deduction, 'total_minor' => $gross - $deduction,
            ])->saveOrFail();
            foreach (array_chunk($lines, 100) as $chunk) {
                DB::table('order_items')->insert(array_map(fn (array $line) => ['order_id' => $order->id] + $line, $chunk));
            }
            if ($coupon) {
                $changed = DB::table('coupons')->where('id', $coupon->id)->where('user_id', $user->id)
                    ->where('status', 'active')->whereNull('used_order_id')
                    ->update(['status' => 'used', 'used_order_id' => $order->id]);
                if ($changed !== 1) {
                    $this->invalid('coupon_id');
                }
            }

            return $order->load('items');
        }, 3);
    }

    // Compare the original ordered lines, not the current catalog. Never duplicate notes in a retry log.
    private function assertReplay(Order $prior, array $input): void
    {
        abort_if($prior->table_id !== $input['table_id'] || $prior->coupon_id !== ($input['coupon_id'] ?? null)
            || $prior->items->count() !== count($input['items']), 409);
        foreach ($input['items'] as $index => $line) {
            $saved = $prior->items[$index];
            abort_if($saved->menu_item_id !== $line['menu_item_id'] || $saved->quantity !== $line['quantity']
                || $saved->note !== ($line['note'] ?? null), 409);
        }
    }

    private function invalid(string $field): never
    {
        throw ValidationException::withMessages([$field => [__('api.validation_failed')]]);
    }
}
