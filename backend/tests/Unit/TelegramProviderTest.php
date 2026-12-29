<?php

namespace Tests\Unit;

use App\Services\Sms\Drivers\TelegramProvider;
use App\Services\Sms\SmsProvider;
use App\Services\Sms\SmsSender;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use PHPUnit\Framework\Attributes\DataProvider;
use Symfony\Component\HttpKernel\Exception\ServiceUnavailableHttpException;
use Tests\TestCase;

class TelegramProviderTest extends TestCase
{
    private const TOKEN = '123456789:AABBCCDDEEFFGGHHIIJJKKLLMMNNOOPP';

    private const CHAT_ID = '-1001234567890';

    private const PHONE = '+994501234567';

    public function test_staging_resolves_telegram_adapter_and_sends_otp_without_logging(): void
    {
        $this->app['env'] = 'staging';
        config([
            'otp.sms_driver' => 'telegram',
            'otp.api_key' => self::TOKEN,
            'otp.sender_id' => self::CHAT_ID,
            'otp.allowlist' => null,
        ]);

        Http::fake([
            'https://api.telegram.org/*' => Http::response(['ok' => true, 'result' => ['message_id' => 1]], 200),
        ]);
        Log::spy();

        $provider = $this->app->make(SmsProvider::class);
        $this->assertInstanceOf(TelegramProvider::class, $provider);
        $this->assertInstanceOf(TelegramProvider::class, $this->app->make(SmsSender::class));

        $provider->send(self::PHONE, '042918');

        Http::assertSent(function (Request $request): bool {
            return $request->method() === 'POST'
                && $request->url() === 'https://api.telegram.org/bot'.self::TOKEN.'/sendMessage'
                && $request['chat_id'] === self::CHAT_ID
                && $request['disable_web_page_preview'] === true
                && str_contains((string) $request['text'], self::PHONE)
                && str_contains((string) $request['text'], '042918');
        });
        Http::assertSentCount(1);

        foreach (['info', 'debug', 'error', 'warning', 'notice', 'critical', 'alert', 'emergency', 'log'] as $method) {
            Log::shouldNotHaveReceived($method);
        }
    }

    #[DataProvider('disallowedEnvironments')]
    public function test_non_staging_environments_fail_closed_without_network_io(string $environment): void
    {
        $this->app['env'] = $environment;
        config([
            'otp.api_key' => self::TOKEN,
            'otp.sender_id' => self::CHAT_ID,
            'otp.allowlist' => null,
        ]);
        Http::fake();

        try {
            (new TelegramProvider)->send(self::PHONE, '654321');
            $this->fail('TelegramProvider must only run in staging.');
        } catch (ServiceUnavailableHttpException $exception) {
            $this->assertSame(503, $exception->getStatusCode());
            $this->assertSame('', $exception->getMessage());
        }

        Http::assertNothingSent();
    }

    public static function disallowedEnvironments(): array
    {
        return [
            'production' => ['production'],
            'local' => ['local'],
            'testing' => ['testing'],
        ];
    }

    #[DataProvider('invalidInputs')]
    public function test_invalid_credentials_or_inputs_fail_closed_before_http(
        ?string $token,
        ?string $chatId,
        string $phone,
        string $code,
    ): void {
        $this->app['env'] = 'staging';
        config([
            'otp.api_key' => $token,
            'otp.sender_id' => $chatId,
            'otp.allowlist' => null,
        ]);
        Http::fake();

        try {
            (new TelegramProvider)->send($phone, $code);
            $this->fail('Invalid credentials or OTP inputs must fail closed.');
        } catch (ServiceUnavailableHttpException $exception) {
            $this->assertSame(503, $exception->getStatusCode());
            $this->assertSame('', $exception->getMessage());
        }

        Http::assertNothingSent();
    }

    public static function invalidInputs(): array
    {
        return [
            'missing token' => [null, self::CHAT_ID, self::PHONE, '654321'],
            'bad token' => ['not-a-bot-token', self::CHAT_ID, self::PHONE, '654321'],
            'missing chat id' => [self::TOKEN, null, self::PHONE, '654321'],
            'bad chat id' => [self::TOKEN, '@publicchannel', self::PHONE, '654321'],
            'bad phone' => [self::TOKEN, self::CHAT_ID, '+15551234567', '654321'],
            'short code' => [self::TOKEN, self::CHAT_ID, self::PHONE, '12345'],
        ];
    }

    public function test_allowlist_permits_listed_phone_and_blocks_unlisted_phone(): void
    {
        $this->app['env'] = 'staging';
        config([
            'otp.api_key' => self::TOKEN,
            'otp.sender_id' => self::CHAT_ID,
            'otp.allowlist' => '+994501234567, +994559876543',
        ]);

        Http::fake([
            'https://api.telegram.org/*' => Http::response(['ok' => true], 200),
        ]);

        (new TelegramProvider)->send('+994559876543', '789012');
        Http::assertSentCount(1);

        try {
            (new TelegramProvider)->send('+994701112233', '789012');
            $this->fail('Unlisted phone must be blocked when SMS_ALLOWLIST is configured.');
        } catch (ServiceUnavailableHttpException $exception) {
            $this->assertSame(503, $exception->getStatusCode());
            $this->assertSame('', $exception->getMessage());
        }

        Http::assertSentCount(1);
    }

    public function test_telegram_error_responses_and_timeouts_throw_empty_503(): void
    {
        $this->app['env'] = 'staging';
        config([
            'otp.api_key' => self::TOKEN,
            'otp.sender_id' => self::CHAT_ID,
            'otp.allowlist' => null,
        ]);

        Http::fake([
            'https://api.telegram.org/*' => Http::sequence()
                ->push(['ok' => false, 'description' => 'Forbidden'], 200)
                ->push(['ok' => false], 500)
                ->pushFailedConnection(),
        ]);

        for ($i = 0; $i < 3; $i++) {
            try {
                (new TelegramProvider)->send(self::PHONE, '654321');
                $this->fail('Failed Telegram delivery must throw ServiceUnavailableHttpException.');
            } catch (ServiceUnavailableHttpException $exception) {
                $this->assertSame(503, $exception->getStatusCode());
                $this->assertSame('', $exception->getMessage());
            }
        }
    }

    public function test_connection_exception_throws_empty_503(): void
    {
        $this->app['env'] = 'staging';
        config([
            'otp.api_key' => self::TOKEN,
            'otp.sender_id' => self::CHAT_ID,
            'otp.allowlist' => null,
        ]);

        Http::fake(static function (): never {
            throw new ConnectionException('cURL error 28: timed out');
        });

        try {
            (new TelegramProvider)->send(self::PHONE, '654321');
            $this->fail('Connection exceptions must be masked as empty 503.');
        } catch (ServiceUnavailableHttpException $exception) {
            $this->assertSame(503, $exception->getStatusCode());
            $this->assertSame('', $exception->getMessage());
        }
    }
}
