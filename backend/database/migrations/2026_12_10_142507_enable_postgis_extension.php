<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    public function up(): void
    {
        $driver = DB::getDriverName();

        // Only isolated tests may omit PostGIS; a misconfigured real runtime must fail.
        if ($driver === 'sqlite' && app()->environment('testing')) {
            return;
        }

        if ($driver !== 'pgsql') {
            throw new RuntimeException('PostGIS requires PostgreSQL; SQLite is supported only for isolated tests.');
        }

        DB::statement('CREATE EXTENSION IF NOT EXISTS postgis');
    }

    public function down(): void
    {
        // The extension may predate this migration and be shared by other schemas.
        // Never remove a shared extension or cascade-delete geometry data on rollback.
    }
};
