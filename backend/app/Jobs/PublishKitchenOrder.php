<?php

namespace App\Jobs;

use App\Enums\OrderStatus;
use App\Events\OrderCreated;
use App\Events\OrderStatusChanged;
use App\Http\Resources\OrderResource;
use App\Models\Order;
use Illuminate\Contracts\Queue\ShouldBeEncrypted;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Queue\Queueable;
use Illuminate\Support\Facades\Bus;
use Illuminate\Support\Facades\Log;
use RuntimeException;
use Throwable;

final class PublishKitchenOrder implements ShouldBeEncrypted, ShouldQueue
{
    use Queueable;

    public int $tries = 3;

    public array $backoff = [2, 10];

    private function __construct(private readonly array $snapshot) {}

    public static function enqueue(Order $order): void
    {
        if (config('broadcasting.default') !== 'reverb') {
            return;
        }
        try {
            // The caller has committed. Keep the transition snapshot, not a model
            // which the worker would rehydrate at a later status.
            $snapshot = (new OrderResource($order->loadMissing('items')))->resolve();
            Bus::dispatch(new self($snapshot));
        } catch (Throwable) {
            // Polling is the fallback. Never expose the request or signed URL,
            // or report an already committed transition as a failed mutation.
            Log::warning('Kitchen notification could not be queued.');
        }
    }

    public function handle(): void
    {
        if (config('broadcasting.default') !== 'reverb') {
            return;
        }
        try {
            event($this->snapshot['status'] === OrderStatus::Paid->value
                ? new OrderCreated($this->snapshot) : new OrderStatusChanged($this->snapshot));
        } catch (Throwable) {
            throw new RuntimeException('Kitchen notification unavailable.');
        }
    }
}
