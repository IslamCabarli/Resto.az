<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    private function postgres(): bool
    {
        if (DB::getDriverName() === 'pgsql') {
            return true;
        }
        if (app()->environment('testing') && DB::getDriverName() === 'sqlite'
            && DB::connection()->getDatabaseName() === ':memory:'
            && in_array(config('database.connections.sqlite.url'), [null, ''], true)
            && config('cache.default') === 'array') {
            return false;
        }
        throw new RuntimeException('Payments require PostgreSQL outside isolated tests.');
    }

    public function up(): void
    {
        $id = $this->postgres() ? 'BIGSERIAL PRIMARY KEY' : 'INTEGER PRIMARY KEY AUTOINCREMENT';
        DB::statement(<<<SQL
            CREATE TABLE payments (
                id {$id}, order_id BIGINT NOT NULL REFERENCES orders(id),
                provider VARCHAR(48) NOT NULL, provider_ref VARCHAR(255) NULL,
                idempotency_key VARCHAR(36) NOT NULL,
                method VARCHAR(16) NOT NULL CHECK (method IN ('apple_pay','google_pay')),
                status VARCHAR(16) NOT NULL CHECK (status IN ('pending','succeeded','failed','refunded')),
                amount_minor BIGINT NOT NULL CHECK (amount_minor >= 0),
                raw_payload JSON NULL, created_at TIMESTAMP NOT NULL, updated_at TIMESTAMP NOT NULL,
                UNIQUE(order_id, idempotency_key), UNIQUE(provider, provider_ref)
            )
            SQL);
        DB::statement("CREATE UNIQUE INDEX payments_one_open_or_settled ON payments (order_id) WHERE status <> 'failed'");
        // T15 records a settlement atomically. T20 will consume these rows for reporting.
        DB::statement(<<<SQL
            CREATE TABLE payouts (
                id {$id}, payment_id BIGINT NOT NULL REFERENCES payments(id),
                restaurant_id BIGINT NOT NULL REFERENCES restaurants(id),
                gross_minor BIGINT NOT NULL CHECK (gross_minor >= 0),
                commission_minor BIGINT NOT NULL CHECK (commission_minor BETWEEN 0 AND gross_minor),
                restaurant_minor BIGINT NOT NULL CHECK (restaurant_minor = gross_minor - commission_minor),
                coupon_minor BIGINT NOT NULL CHECK (coupon_minor BETWEEN 0 AND gross_minor),
                status VARCHAR(16) NOT NULL CHECK (status IN ('pending','settled','reversed')),
                created_at TIMESTAMP NOT NULL, updated_at TIMESTAMP NOT NULL
            )
            SQL);
        DB::statement("CREATE UNIQUE INDEX payouts_original ON payouts (payment_id) WHERE status <> 'reversed'");
        DB::statement("CREATE UNIQUE INDEX payouts_reversal ON payouts (payment_id) WHERE status = 'reversed'");
        DB::statement('CREATE INDEX payouts_restaurant_time ON payouts (restaurant_id, created_at)');
    }

    public function down(): void
    {
        $this->postgres();
        if (! DB::connection()->pretending() && (DB::table('payments')->exists() || DB::table('payouts')->exists())) {
            throw new RuntimeException('Refusing to remove nonempty payment storage.');
        }
        Schema::drop('payouts');
        Schema::drop('payments');
    }
};
