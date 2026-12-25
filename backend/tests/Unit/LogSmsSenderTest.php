<?php

namespace Tests\Unit;

use App\Services\Sms\LogSmsSender;
use App\Services\Sms\NoneSmsProvider;
use App\Services\Sms\SmsProvider;
use App\Services\Sms\SmsSender;
use Illuminate\Support\Facades\Log;
use PHPUnit\Framework\Attributes\DataProvider;
use Symfony\Component\HttpKernel\Exception\ServiceUnavailableHttpException;
use Tests\TestCase;

class LogSmsSenderTest extends TestCase
{
    public static function sandboxes(): array
    {
        return [['local'], ['staging']];
    }

    #[DataProvider('sandboxes')]
    public function test_sender_emits_only_one_fixed_redacted_event_without_arguments_or_context(string $environment): void
    {
        $this->app['env'] = $environment;
        config(['app.debug' => true, 'otp.sms_driver' => 'log']);
        Log::spy();
        $this->app->make(SmsProvider::class)->send('+994501234567', '123456');
        Log::shouldHaveReceived('info')->once()->with('Sandbox OTP challenge issued.');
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
        return ['testing' => ['testing'], 'other' => ['other'], 'production' => ['production']];
    }

    public function test_none_is_a_real_binding_that_never_claims_delivery(): void
    {
        config(['otp.sms_driver' => 'none']);
        $this->assertInstanceOf(NoneSmsProvider::class, $this->app->make(SmsProvider::class));
        $this->expectException(ServiceUnavailableHttpException::class);
        $this->app->make(SmsSender::class)->send('+994501234567', '654321');
    }

    public static function invalidDrivers(): iterable
    {
        foreach (['log', 'LOG', 'missing', 'unavailable', '', LogSmsSender::class, '../log', null, []] as $driver) {
            yield [$driver];
        }
    }

    #[DataProvider('invalidDrivers')]
    public function test_production_cannot_load_log_or_uninstalled_adapters(mixed $driver): void
    {
        $this->app['env'] = 'production';
        config(['otp.sms_driver' => $driver]);
        $this->expectException(ServiceUnavailableHttpException::class);
        $this->app->make(SmsProvider::class);
    }

    public function test_container_resolves_sandbox_and_unknown_drivers_fail_closed(): void
    {
        $this->app['env'] = 'local';
        config(['otp.sms_driver' => 'log']);
        $this->assertInstanceOf(LogSmsSender::class, $this->app->make(SmsSender::class));
        config(['otp.sms_driver' => 'not-implemented']);
        $this->expectException(ServiceUnavailableHttpException::class);
        $this->app->make(SmsSender::class);
    }
}
