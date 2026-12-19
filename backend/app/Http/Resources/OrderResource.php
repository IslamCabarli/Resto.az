<?php

namespace App\Http\Resources;

use App\Models\OrderItem;
use Illuminate\Http\Request;

final class OrderResource extends ApiResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => (int) $this->id,
            'status' => $this->status->value,
            'restaurant_id' => (int) $this->restaurant_id,
            'table' => ['id' => (int) $this->table_id, 'number' => (int) $this->table_number],
            'items' => $this->resource->getRelation('items')->map(fn (OrderItem $item) => [
                'menu_item_id' => (int) $item->menu_item_id,
                'name' => $item->name_snapshot,
                'quantity' => (int) $item->quantity,
                'unit_price_minor' => (int) $item->unit_price_minor,
                'note' => $item->note,
            ])->values()->all(),
            'subtotal_minor' => (int) $this->subtotal_minor,
            'discount_minor' => (int) $this->discount_minor,
            'coupon_minor' => (int) $this->coupon_minor,
            'total_minor' => (int) $this->total_minor,
            'created_at' => $this->created_at->toIso8601String(),
        ];
    }
}
