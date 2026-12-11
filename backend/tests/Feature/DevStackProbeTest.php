<?php

namespace Tests\Feature;

use PHPUnit\Framework\Attributes\DataProvider;
use PHPUnit\Framework\TestCase;
use Symfony\Component\Process\Process;

class DevStackProbeTest extends TestCase
{
    #[DataProvider('nonLocalEnvironments')]
    public function test_it_rejects_non_local_environments(string $environment): void
    {
        $process = $this->runProbe(['APP_ENV' => $environment]);

        $this->assertSame(1, $process->getExitCode());
        $this->assertSame('', $process->getOutput());
        $this->assertStringContainsString('This verification is local-only.', $process->getErrorOutput());
    }

    /** @return array<string, array{string}> */
    public static function nonLocalEnvironments(): array
    {
        return [
            'testing' => ['testing'],
            'production' => ['production'],
        ];
    }

    public function test_it_rejects_sqlite_in_a_local_probe(): void
    {
        $process = $this->runProbe([]);

        $this->assertSame(1, $process->getExitCode());
        $this->assertSame('', $process->getOutput());
        $this->assertStringContainsString('Expected PostgreSQL', $process->getErrorOutput());
    }

    public function test_it_fails_without_exposing_connection_details(): void
    {
        $canary = 'probe-secret-must-not-appear';
        $process = $this->runProbe([
            'DB_CONNECTION' => 'pgsql',
            'DB_HOST' => '127.0.0.1',
            'DB_PORT' => '1',
            'DB_DATABASE' => 'resto_probe_no_connection',
            'DB_USERNAME' => 'resto_probe',
            'DB_PASSWORD' => $canary,
            'CACHE_STORE' => 'redis',
            'QUEUE_CONNECTION' => 'redis',
            'REDIS_CLIENT' => 'predis',
        ]);

        $this->assertSame(1, $process->getExitCode());
        $this->assertSame('', $process->getOutput());
        $this->assertStringContainsString('Connection/runtime check failed', $process->getErrorOutput());
        $this->assertStringNotContainsString($canary, $process->getErrorOutput());
        $this->assertStringNotContainsString('resto_probe_no_connection', $process->getErrorOutput());
    }

    /** @param array<string, string> $overrides */
    private function runProbe(array $overrides): Process
    {
        $backend = dirname(__DIR__, 2);
        $environment = array_replace([
            'APP_ENV' => 'local',
            'APP_CONFIG_CACHE' => sys_get_temp_dir().'/resto-probe-'.bin2hex(random_bytes(12)).'.php',
            'DB_URL' => '',
            'DB_CONNECTION' => 'sqlite',
            'DB_DATABASE' => ':memory:',
            'CACHE_STORE' => 'array',
            'QUEUE_CONNECTION' => 'sync',
        ], $overrides);
        $process = new Process([PHP_BINARY, $backend.'/tools/verify-dev-stack.php'], $backend, $environment);
        $process->setTimeout(15);
        $process->run();

        return $process;
    }
}
