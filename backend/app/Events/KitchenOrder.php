<?php

namespace App\Events;

use Illuminate\Broadcasting\PrivateChannel;
use Illuminate\Contracts\Broadcasting\ShouldBroadcastNow;

// Emitted only inside the encrypted delivery job. No Eloquent serialization.
abstract readonly class KitchenOrder implements ShouldBroadcastNow
{
    public function __construct(private array $snapshot) {}

    public function broadcastOn(): PrivateChannel
    {
        return new PrivateChannel('restaurant.'.$this->snapshot['restaurant_id'].'.orders');
    }

    public function broadcastWith(): array
    {
        return $this->snapshot;
    }

    public function broadcastAs(): string
    {
        return class_basename($this);
    }
}
