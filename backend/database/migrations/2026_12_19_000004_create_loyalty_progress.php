<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    private function guard(): void
    {
        if (DB::getDriverName() === 'pgsql') {
            return;
        }
        if (! (app()->environment('testing') && DB::getDriverName() === 'sqlite'
            && DB::connection()->getDatabaseName() === ':memory:'
            && in_array(config('database.connections.sqlite.url'), [null, ''], true)
            && config('cache.default') === 'array')) {
            throw new RuntimeException('Loyalty requires PostgreSQL outside isolated tests.');
        }
    }

    public function up(): void
    {
        $this->guard();
        DB::statement(<<<'SQL'
            CREATE TABLE loyalty_progress (
                user_id BIGINT NOT NULL PRIMARY KEY REFERENCES users(id),
                qualifying_payments_count SMALLINT NOT NULL DEFAULT 0 CHECK (qualifying_payments_count BETWEEN 0 AND 9)
            )
            SQL);
        // Keep a receipt even after a cycle resets: an old event must never count twice.
        DB::statement(<<<'SQL'
            CREATE TABLE loyalty_order_credits (
                order_id BIGINT NOT NULL PRIMARY KEY REFERENCES orders(id),
                user_id BIGINT NOT NULL REFERENCES loyalty_progress(user_id),
                credited_at TIMESTAMP NOT NULL,
                reversed_at TIMESTAMP NULL
            )
            SQL);
        DB::statement('CREATE INDEX loyalty_credits_user ON loyalty_order_credits (user_id)');
    }

    public function down(): void
    {
        $this->guard();
        if (! DB::connection()->pretending() && (DB::table('loyalty_order_credits')->exists() || DB::table('loyalty_progress')->exists())) {
            throw new RuntimeException('Refusing to remove nonempty loyalty storage.');
        }
        Schema::drop('loyalty_order_credits');
        Schema::drop('loyalty_progress');
    }
};
