<?php

namespace Tests\Feature;

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;
use RuntimeException;
use Tests\TestCase;

class PostgisMigrationTest extends TestCase
{
    public function test_it_enables_postgis_idempotently_on_postgresql(): void
    {
        DB::shouldReceive('getDriverName')->once()->andReturn('pgsql');
        DB::shouldReceive('statement')
            ->once()
            ->with('CREATE EXTENSION IF NOT EXISTS postgis')
            ->andReturn(true);

        $this->migration()->up();
    }

    public function test_it_does_not_run_postgresql_sql_on_sqlite(): void
    {
        DB::shouldReceive('getDriverName')->once()->andReturn('sqlite');
        DB::shouldReceive('statement')->never();

        $this->migration()->up();
    }

    public function test_it_rejects_a_wrong_database_driver(): void
    {
        DB::shouldReceive('getDriverName')->once()->andReturn('mysql');
        DB::shouldReceive('statement')->never();
        $this->expectException(RuntimeException::class);

        $this->migration()->up();
    }

    public function test_it_does_not_silently_skip_postgis_in_non_test_sqlite(): void
    {
        $this->app->detectEnvironment(fn () => 'local');
        DB::shouldReceive('getDriverName')->once()->andReturn('sqlite');
        DB::shouldReceive('statement')->never();
        $this->expectException(RuntimeException::class);

        $this->migration()->up();
    }

    public function test_rollback_preserves_a_potentially_preexisting_extension(): void
    {
        DB::shouldReceive('statement')->never();

        $this->migration()->down();
    }

    private function migration(): Migration
    {
        return require database_path('migrations/2026_12_10_142507_enable_postgis_extension.php');
    }
}
