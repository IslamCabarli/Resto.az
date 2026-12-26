<?php

use Illuminate\Database\Migrations\Migration;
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
        throw new RuntimeException('Refund journal requires PostgreSQL outside isolated tests.');
    }

    public function up(): void
    {
        $this->guard();
        DB::statement(<<<'SQL'
            CREATE TABLE sandbox_refunds (
                payment_id BIGINT PRIMARY KEY REFERENCES payments(id),
                restaurant_id BIGINT NOT NULL REFERENCES restaurants(id),
                approved_by BIGINT NOT NULL REFERENCES users(id),
                approver_role VARCHAR(12) NOT NULL CHECK (approver_role IN ('owner','manager')),
                prior_status VARCHAR(12) NOT NULL CHECK (prior_status IN ('paid','accepted')),
                reason VARCHAR(24) NOT NULL CHECK (reason IN ('unavailable','duplicate','guest_request')),
                amount_minor BIGINT NOT NULL CHECK (amount_minor >= 0),
                created_at TIMESTAMP NOT NULL
            )
            SQL);
    }

    public function down(): void
    {
        $this->guard();
        if (! DB::connection()->pretending() && DB::table('sandbox_refunds')->exists()) {
            throw new RuntimeException('Cannot drop a populated refund journal.');
        }
        Schema::drop('sandbox_refunds');
    }
};
