<?php

namespace Tests\Unit;

use App\Services\Sms\LogSmsSender;
use App\Services\Sms\SmsSender;
use Illuminate\Support\Facades\Log;
use PHPUnit\Framework\Attributes\DataProvider;
use Symfony\Component\HttpKernel\Exception\ServiceUnavailableHttpException;
use Tests\TestCase;

class LogSmsSenderTest extends TestCase
{
    public function test_local_sender_emits_only_one_fixed_redacted_event_without_arguments_or_context(): void
    {
        $this->app['env'] = 'local';
        config(['app.debug' => true]);
        Log::spy();
        (new LogSmsSender)->send('+994501234567', '123456');
        Log::shouldHaveReceived('info')->once()->with('Local OTP challenge issued.');
        foreach (['debug', 'error', 'warning', 'notice', 'critical', 'alert', 'emergency', 'log', 'withContext', 'shareContext'] as $method) {
            Log::shouldNotHaveReceived($method);
        }
    }

    #[DataProvider('nonlocalEnvironments')]
    public function test_nonlocal_sender_fails_closed_even_with_debug_true_and_never_logs(string $environment): void
    {
        $this->app['env'] = $environment;
        config(['app.debug' => true]);
        Log::spy();
        try {
            (new LogSmsSender)->send('+994501234567', '654321');
            $this->fail('The local sender must not claim nonlocal SMS delivery.');
        } catch (ServiceUnavailableHttpException $exception) {
            $this->assertSame(503, $exception->getStatusCode());
            $this->assertSame('', $exception->getMessage());
        }
        foreach (['info', 'debug', 'error', 'warning', 'notice', 'critical', 'alert', 'emergency', 'log'] as $method) {
            Log::shouldNotHaveReceived($method);
        }
    }

    public static function nonlocalEnvironments(): array
    {
        return ['testing' => ['testing'], 'staging' => ['staging'], 'production' => ['production']];
    }

    public function test_container_defaults_to_the_local_guarded_log_sender_and_unknown_drivers_fail_closed(): void
    {
        config(['otp.sms_driver' => 'log']);
        $this->assertInstanceOf(LogSmsSender::class, $this->app->make(SmsSender::class));
        config(['otp.sms_driver' => 'not-implemented']);
        $this->expectException(ServiceUnavailableHttpException::class);
        $this->app->make(SmsSender::class);
    }
}
