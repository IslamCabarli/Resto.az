<?php

namespace Tests\Unit;

use PHPUnit\Framework\TestCase;

class StagingBroadcastConfigTest extends TestCase
{
    public function test_private_staging_connection_preserves_the_tls_identity(): void
    {
        foreach (['192.0.2.22', 'stage.resto.test'] as $host) {
            $config = $this->settings(['REVERB_HOST' => $host]);
            $this->assertSame('reverb', $config['default']);
            $reverb = $config['connections']['reverb'];
            $this->assertSame($host, $reverb['options']['host']);
            $this->assertTrue($reverb['options']['useTLS']);
            $this->assertSame([CURLOPT_CONNECT_TO => ["{$host}:9443:gateway:9443"]], $reverb['client_options']['curl']);
            $this->assertFalse($reverb['client_options']['allow_redirects']);
            $this->assertArrayNotHasKey('verify', $reverb['client_options']);
        }
    }

    public function test_override_is_scoped_and_normal_connections_stay_direct(): void
    {
        foreach (['APP_ENV' => 'production', 'REVERB_SCHEME' => 'http', 'REVERB_PORT' => '443'] as $key => $value) {
            $this->assertSame('null', $this->settings([$key => $value])['default']);
        }
        $normal = $this->settings(['REVERB_STAGING_GATEWAY' => 'false', 'REVERB_PORT' => '443']);
        $this->assertSame('reverb', $normal['default']);
        $this->assertArrayNotHasKey('curl', $normal['connections']['reverb']['client_options']);
    }

    private function settings(array $overrides): array
    {
        $server = $_SERVER;
        $environment = $_ENV;
        try {
            $values = $overrides + [
                'APP_ENV' => 'staging', 'BROADCAST_CONNECTION' => 'reverb',
                'REVERB_HOST' => '192.0.2.22', 'REVERB_PORT' => '9443', 'REVERB_SCHEME' => 'https',
                'REVERB_STAGING_GATEWAY' => 'true', 'REVERB_APP_ID' => 'fixture',
                'REVERB_APP_KEY' => 'fixture', 'REVERB_APP_SECRET' => bin2hex(random_bytes(32)),
            ];
            $_SERVER = $values + $server;
            $_ENV = $values + $environment;

            return require __DIR__.'/../../config/broadcasting.php';
        } finally {
            $_ENV = $environment;
            $_SERVER = $server;
        }
    }
}
