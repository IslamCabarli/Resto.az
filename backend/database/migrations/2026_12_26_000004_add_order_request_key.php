<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    private function guard(): void
    {
        if (DB::getDriverName() === 'pgsql' || (app()->environment('testing') && DB::getDriverName() === 'sqlite'
            && DB::connection()->getDatabaseName() === ':memory:' && config('cache.default') === 'array'
            && in_array(config('database.connections.sqlite.url'), [null, ''], true))) {
            return;
        }
        throw new RuntimeException('Order retry protection requires PostgreSQL outside isolated tests.');
    }

    public function up(): void
    {
        $this->guard();
        Schema::table('orders', function (Blueprint $table): void {
            $table->uuid('request_key')->nullable();
            $table->unique(['user_id', 'request_key']);
        });
    }

    public function down(): void
    {
        $this->guard();
        if (! DB::connection()->pretending() && DB::table('orders')->whereNotNull('request_key')->exists()) {
            throw new RuntimeException('Refusing to remove existing order retry keys.');
        }
        Schema::table('orders', function (Blueprint $table): void {
            $table->dropUnique(['user_id', 'request_key']);
            $table->dropColumn('request_key');
        });
    }
};
