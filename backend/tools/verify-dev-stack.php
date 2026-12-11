<?php

namespace Resto\DevTools;

use Illuminate\Contracts\Console\Kernel;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Queue;
use Illuminate\Support\Facades\Redis;
use RuntimeException;
use Throwable;

final class DevStackCheckFailed extends RuntimeException {}

// This payload is pushed, popped and deleted, never executed by a worker.
final class DevStackProbeJob
{
    public function handle(): void {}
}

/** @return array<string, bool|string> */
function verifyDevStack(): array
{
    $check = static function (bool $condition, string $message): void {
        if (! $condition) {
            throw new DevStackCheckFailed($message);
        }
    };

    // Reject an explicit non-local override even if stale config was cached.
    $environmentOverride = getenv('APP_ENV');
    $check($environmentOverride === false || $environmentOverride === 'local', 'This verification is local-only.');
    $check(PHP_VERSION_ID >= 80300, 'PHP 8.3 or later is required.');

    $basePath = dirname(__DIR__);
    require $basePath.'/vendor/autoload.php';
    $app = require $basePath.'/bootstrap/app.php';
    $app->make(Kernel::class)->bootstrap();

    $check($app->environment('local'), 'This verification is local-only.');
    $check(DB::getDriverName() === 'pgsql', 'Expected PostgreSQL, not an isolated test database.');
    $check(config('cache.default') === 'redis', 'Expected Redis cache.');
    $check(config('queue.default') === 'redis', 'Expected Redis queue.');
    $check(config('database.redis.client') === 'predis', 'Expected the Predis client.');

    $postgres = DB::selectOne('SHOW server_version')->server_version;
    $postgis = DB::selectOne("SELECT extversion FROM pg_extension WHERE extname = 'postgis'")?->extversion;
    $check(is_string($postgres) && str_starts_with($postgres, '16.'), 'Expected PostgreSQL 16.');
    $check(is_string($postgis) && str_starts_with($postgis, '3.4.'), 'Expected PostGIS 3.4; run migrations first.');
    $ping = (string) Redis::connection()->ping();
    $check($ping === 'PONG', 'Redis ping failed.');

    $nonce = bin2hex(random_bytes(12));
    $cacheKey = 't01:cache:'.$nonce;
    $queueName = 't01:queue:'.$nonce;
    $queue = Queue::connection('redis');

    try {
        Cache::put($cacheKey, 'ok', 30);
        $check(Cache::get($cacheKey) === 'ok', 'Redis cache round trip failed.');
        $id = $queue->push(new DevStackProbeJob, '', $queueName);
        $check(is_string($id) && $id !== '', 'Redis queue push failed.');
        $check($queue->size($queueName) === 1, 'Expected one probe in the isolated queue.');
        $job = $queue->pop($queueName);
        $check($job !== null, 'Redis queue pop failed.');
        $job->delete();
        $check($queue->size($queueName) === 0, 'The isolated probe queue did not empty.');
    } finally {
        Cache::forget($cacheKey);
        $queue->clear($queueName);
    }

    return [
        'php' => PHP_VERSION,
        'laravel' => $app->version(),
        'postgres' => $postgres,
        'postgis' => $postgis,
        'redis_ping' => $ping,
        'redis_client' => config('database.redis.client'),
        'cache_round_trip' => true,
        'queue_push_pop_delete' => true,
    ];
}

try {
    // Only versions, configuration names and boolean results are printed; no secrets.
    echo json_encode(verifyDevStack(), JSON_PRETTY_PRINT | JSON_THROW_ON_ERROR).PHP_EOL;
} catch (Throwable $exception) {
    // Laravel's standalone console exception renderer does not guarantee exit 1.
    $message = $exception instanceof DevStackCheckFailed
        ? $exception->getMessage()
        : 'Connection/runtime check failed ('.$exception::class.'); verify local configuration and migrations.';
    fwrite(STDERR, 'Dev stack verification failed: '.$message.PHP_EOL);
    exit(1);
}
