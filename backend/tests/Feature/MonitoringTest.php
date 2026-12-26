<?php

namespace Tests\Feature;

use App\Support\SentrySignal;
use Illuminate\Contracts\Queue\Job;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Client\Request;
use Illuminate\Queue\Events\JobFailed;
use Illuminate\Queue\Events\Looping;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Queue;
use Illuminate\Support\Facades\Redis;
use Illuminate\Support\Facades\Route;
use Mockery;
use RuntimeException;
use Tests\TestCase;

final class MonitoringTest extends TestCase
{
    use RefreshDatabase;

    private const DSN = 'https://public@errors.test/42';

    private const PRIVATE = 'fixture-phone otp bearer private-table';

    protected function beforeRefreshingDatabase(): void
    {
        $this->assertTrue(app()->environment('testing'));
        $this->assertSame('sqlite', config('database.default'));
        $this->assertSame(':memory:', config('database.connections.sqlite.database'));
        $this->assertContains(config('database.connections.sqlite.url'), [null, '']);
        $this->assertSame('array', config('cache.default'));
    }

    public function test_missing_and_malformed_settings_never_send(): void
    {
        Http::fake();
        foreach (['', 'http://public@errors.test/1', 'https://public:secret@errors.test/1', self::DSN.'?query', self::DSN.'/extra'] as $dsn) {
            config(['services.sentry.dsn' => $dsn]);
            SentrySignal::capture('api');
            $this->assertNull(SentrySignal::envelope($dsn, 'queue', 'production'));
        }
        $this->assertNull(SentrySignal::envelope(self::DSN, self::PRIVATE, 'production'));
        $this->assertNull(SentrySignal::envelope(self::DSN, 'api', self::PRIVATE));
        Http::assertNothingSent();
    }

    public function test_api_and_failed_job_emit_only_fixed_categories_without_diagnostics(): void
    {
        config(['services.sentry.dsn' => self::DSN]);
        Http::fake(['*' => Http::response([], 200)]);
        Route::get('/api/v1/_incident', static fn () => throw new RuntimeException(self::PRIVATE));
        for ($i = 0; $i < 2; $i++) {
            $this->getJson('/api/v1/_incident?token=fixture', ['Authorization' => 'Bearer fixture'])->assertStatus(500);
            event(new JobFailed('redis', Mockery::mock(Job::class), new RuntimeException(self::PRIVATE)));
        }
        Http::assertSentCount(2);
        $messages = Http::recorded()->map(function (array $pair) {
            /** @var Request $request */
            $request = $pair[0];
            $this->assertSame('https://errors.test/api/42/envelope/', $request->url());
            $this->assertTrue($request->hasHeader('X-Sentry-Auth', 'Sentry sentry_version=7, sentry_key=public'));
            $this->assertFalse($request->hasHeader('Authorization'));
            $this->assertStringNotContainsString('fixture', $request->body());
            [$head, $type, $body] = explode("\n", trim($request->body()));
            $event = json_decode($body, true, 16, JSON_THROW_ON_ERROR);
            $this->assertSame(['event_id', 'timestamp', 'level', 'environment', 'platform', 'message'], array_keys($event));
            $this->assertSame(['event_id' => $event['event_id']], json_decode($head, true));
            $this->assertSame(['type' => 'event'], json_decode($type, true));

            return $event['message'];
        })->all();
        $this->assertSame(['Resto API error', 'Resto background job failed'], $messages);
    }

    public function test_transport_failure_cannot_replace_original_error(): void
    {
        config(['services.sentry.dsn' => self::DSN]);
        Http::fake(static fn () => throw new RuntimeException(self::PRIVATE));
        Route::get('/api/v1/_transport', static fn () => throw new RuntimeException(self::PRIVATE));
        $this->getJson('/api/v1/_transport')->assertStatus(500)->assertDontSee(self::PRIVATE);
    }

    public function test_redis_failure_discloses_no_component_or_exception_details(): void
    {
        config(['queue.default' => 'redis']);
        Redis::shouldReceive('connection')->once()->andThrow(new RuntimeException(self::PRIVATE));
        $this->getJson('/api/v1/health')->assertStatus(503)->assertHeader('Retry-After', '30')
            ->assertJsonPath('code', 'service_unavailable')->assertDontSee(self::PRIVATE)->assertDontSee('redis');
    }

    public function test_unreadable_queue_is_unhealthy(): void
    {
        Queue::shouldReceive('connection')->once()->andThrow(new RuntimeException(self::PRIVATE));
        $this->getJson('/api/v1/health')->assertStatus(503)->assertHeader('Retry-After', '30')
            ->assertDontSee(self::PRIVATE)->assertDontSee('queue');
    }

    public function test_deployed_worker_heartbeat_is_scoped_and_expires(): void
    {
        $this->freezeTime();
        config(['app.env' => 'staging', 'cache.default' => 'redis', 'cache.stores.redis' => ['driver' => 'array'],
            'queue.default' => 'redis', 'queue.connections.redis.queue' => 'default']);
        Redis::shouldReceive('connection->ping')->andReturn('PONG');
        Queue::shouldReceive('connection->size')->andReturn(0);
        event(new Looping('redis', 'other'));
        $this->getJson('/api/v1/health')->assertStatus(503);
        event(new Looping('redis', 'default'));
        $this->getJson('/api/v1/health')->assertExactJson(['status' => 'ok'])->assertOk();
        $this->travel(121)->seconds();
        $this->getJson('/api/v1/health')->assertStatus(503);
    }
}
