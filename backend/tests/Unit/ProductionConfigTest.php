<?php

namespace Tests\Unit;

use App\Support\ProductionConfig;
use PHPUnit\Framework\Attributes\DataProvider;
use RuntimeException;
use Tests\TestCase;

final class ProductionConfigTest extends TestCase
{
    public function test_explicit_production_settings_boot_without_network_services(): void
    {
        $this->configure([]);
        ProductionConfig::check();
        $this->assertSame('https://qr.example', config('tables.qr_base_url'));
        $this->assertSame(['https://store.example'], config('cors.allowed_origins'));
        $this->assertFalse(config('cors.supports_credentials'));
        $this->assertSame([], config('sanctum.guard'));
        $this->assertSame(['store.example'], config('sanctum.stateful'));
    }

    public static function invalidSettings(): iterable
    {
        foreach (['APP_KEY', 'APP_URL', 'QR_HOST', 'DB_HOST', 'DB_DATABASE', 'DB_USERNAME', 'DB_PASSWORD',
            'REDIS_HOST', 'REDIS_PASSWORD', 'REVERB_SERVER_HOST', 'REVERB_SERVER_PORT', 'REVERB_HOST',
            'REVERB_PORT', 'REVERB_SCHEME', 'REVERB_APP_ID', 'REVERB_APP_KEY', 'REVERB_APP_SECRET'] as $key) {
            yield $key => [[$key => '']];
        }
        yield 'debug' => [['APP_DEBUG' => 'true']];
        yield 'plain API' => [['APP_URL' => 'http://api.example']];
        yield 'userinfo' => [['APP_URL' => 'https://name@api.example']];
        yield 'QR with path' => [['QR_HOST' => 'qr.example/path']];
        yield 'mixed QR settings' => [['QR_BASE_URL' => 'https://other.example']];
        yield 'insecure publication' => [['REVERB_SCHEME' => 'http']];
        yield 'bad port' => [['REVERB_PORT' => '443oops']];
        yield 'out of range' => [['REVERB_SERVER_PORT' => '65536']];
    }

    #[DataProvider('invalidSettings')]
    public function test_invalid_production_settings_refuse_boot(array $overrides): void
    {
        $this->configure($overrides);
        $this->expectException(RuntimeException::class);
        $this->expectExceptionMessage('production configuration');
        ProductionConfig::check();
    }

    private function configure(array $overrides): void
    {
        $secret = bin2hex(random_bytes(32));
        $environment = $overrides + [
            'APP_ENV' => 'production', 'APP_DEBUG' => 'false', 'APP_KEY' => 'base64:'.base64_encode(random_bytes(32)),
            'APP_URL' => 'https://api.example', 'QR_HOST' => 'qr.example', 'QR_BASE_URL' => '',
            'CORS_ALLOWED_ORIGINS' => 'https://store.example, *, https://*.example',
            'SANCTUM_STATEFUL_DOMAINS' => 'store.example',
            'DB_CONNECTION' => 'pgsql', 'DB_HOST' => 'db.invalid', 'DB_DATABASE' => 'fixture',
            'DB_USERNAME' => 'fixture', 'DB_PASSWORD' => $secret, 'DB_URL' => '',
            'REDIS_HOST' => 'redis.invalid', 'REDIS_PASSWORD' => $secret, 'REDIS_CLIENT' => 'predis',
            'CACHE_STORE' => 'redis', 'QUEUE_CONNECTION' => 'redis', 'SESSION_DRIVER' => 'array',
            'BROADCAST_CONNECTION' => 'reverb', 'REVERB_HOST' => 'socket.example', 'REVERB_PORT' => '443',
            'REVERB_SCHEME' => 'https', 'REVERB_SERVER_HOST' => '0.0.0.0', 'REVERB_SERVER_PORT' => '8080',
            'REVERB_APP_ID' => 'fixture', 'REVERB_APP_KEY' => 'public-example', 'REVERB_APP_SECRET' => $secret,
            'REVERB_STAGING_GATEWAY' => 'false', 'SMS_DRIVER' => 'none', 'PAYMENT_PROVIDER' => 'none',
        ];
        $server = $_SERVER;
        $env = $_ENV;
        try {
            $_SERVER = $environment + $server;
            $_ENV = $environment + $env;
            foreach (['app', 'tables', 'database', 'cache', 'queue', 'broadcasting', 'reverb', 'cors', 'sanctum'] as $file) {
                config([$file => require config_path($file.'.php')]);
            }
        } finally {
            $_SERVER = $server;
            $_ENV = $env;
        }
    }
}
