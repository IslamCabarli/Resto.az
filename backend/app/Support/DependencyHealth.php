<?php

namespace App\Support;

use Illuminate\Queue\Events\Looping;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Queue;
use Illuminate\Support\Facades\Redis;
use RuntimeException;
use Throwable;

final class DependencyHealth
{
    private static function heartbeat(): string
    {
        return 'resto:worker:'.hash('sha256', config('app.env').'|'.config('queue.connections.redis.queue'));
    }

    public static function worker(Looping $event): void
    {
        if ($event->connectionName !== 'redis' || ! in_array(config('queue.connections.redis.queue'), explode(',', (string) $event->queue), true)) {
            return;
        }
        try {
            // Expire automatically if this worker stops making progress.
            Cache::put(self::heartbeat(), true, 120);
        } catch (Throwable) {
            // A telemetry failure must never abort a worker loop.
        }
    }

    public static function check(): void
    {
        DB::connection()->select('SELECT 1');
        $deployed = in_array(config('app.env'), ['staging', 'production'], true);
        $redis = config('queue.default') === 'redis';
        if ($deployed && (! $redis || config('cache.default') !== 'redis')) {
            throw new RuntimeException;
        }
        if ($redis || config('cache.default') === 'redis') {
            $pong = Redis::connection()->ping();
            if ($pong !== true && strtoupper((string) $pong) !== 'PONG') {
                throw new RuntimeException;
            }
        }
        // Inspect the actual configured queue, without sending a job or exposing counts.
        $size = Queue::connection()->size();
        if (! is_int($size) || $size < 0 || ($deployed && Cache::get(self::heartbeat()) !== true)) {
            throw new RuntimeException;
        }
    }
}
