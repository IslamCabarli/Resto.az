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
            && in_array(config('database.connections.sqlite.url'), [null, ''], true)) {
            return false;
        }

        throw new RuntimeException('Orders require PostgreSQL outside isolated tests.');
    }

    public function up(): void
    {
        $postgres = $this->postgres();
        // No orders exist yet. Do not invent parents for any pre-existing review.
        if (! DB::connection()->pretending() && DB::table('reviews')->exists()) {
            throw new RuntimeException('Resolve pre-existing review order links before migrating.');
        }
        $id = $postgres ? 'BIGSERIAL PRIMARY KEY' : 'INTEGER PRIMARY KEY AUTOINCREMENT';
        // SQLite permits a forward FK reference. PostgreSQL adds both links below.
        $link = $postgres ? '' : 'REFERENCES orders(id)';
        DB::statement(<<<SQL
            CREATE TABLE coupons (
                id {$id}, user_id BIGINT NOT NULL REFERENCES users(id),
                amount_minor INTEGER NOT NULL CHECK (amount_minor > 0),
                status VARCHAR(16) NOT NULL DEFAULT 'active' CHECK (status IN ('active','used','expired')),
                expires_at TIMESTAMP NULL,
                used_order_id BIGINT NULL UNIQUE {$link},
                earned_order_id BIGINT NULL UNIQUE {$link},
                CHECK ((status = 'used') = (used_order_id IS NOT NULL))
            )
            SQL);
        DB::statement('CREATE INDEX coupons_user_status ON coupons (user_id, status)');
        DB::statement(<<<SQL
            CREATE TABLE orders (
                id {$id},
                user_id BIGINT NOT NULL REFERENCES users(id),
                restaurant_id BIGINT NOT NULL REFERENCES restaurants(id),
                table_id BIGINT NOT NULL REFERENCES tables(id),
                table_number INTEGER NOT NULL,
                status VARCHAR(16) NOT NULL DEFAULT 'created'
                    CHECK (status IN ('created','paid','accepted','preparing','ready','served','cancelled','refunded')),
                subtotal_minor BIGINT NOT NULL CHECK (subtotal_minor >= 0),
                discount_minor BIGINT NOT NULL CHECK (discount_minor BETWEEN 0 AND subtotal_minor),
                coupon_minor BIGINT NOT NULL CHECK (coupon_minor BETWEEN 0 AND subtotal_minor - discount_minor),
                total_minor BIGINT NOT NULL CHECK (total_minor = subtotal_minor - discount_minor - coupon_minor),
                coupon_id BIGINT NULL UNIQUE REFERENCES coupons(id),
                note TEXT NULL, created_at TIMESTAMP NOT NULL, updated_at TIMESTAMP NOT NULL
            )
            SQL);
        DB::statement('CREATE INDEX orders_user_history ON orders (user_id, created_at DESC, id DESC)');
        DB::statement('CREATE INDEX orders_restaurant_status ON orders (restaurant_id, status, id)');
        DB::statement('CREATE INDEX orders_table ON orders (table_id)');
        DB::statement(<<<SQL
            CREATE TABLE order_items (
                id {$id}, order_id BIGINT NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
                menu_item_id BIGINT NOT NULL REFERENCES menu_items(id),
                name_snapshot TEXT NOT NULL, quantity BIGINT NOT NULL CHECK (quantity >= 1),
                unit_price_minor INTEGER NOT NULL CHECK (unit_price_minor >= 0), note TEXT NULL
            )
            SQL);
        DB::statement('CREATE INDEX order_items_order ON order_items (order_id, id)');
        DB::statement('CREATE INDEX order_items_menu_item ON order_items (menu_item_id)');

        if ($postgres) {
            DB::statement('ALTER TABLE coupons ADD CONSTRAINT coupons_used_order_fk FOREIGN KEY (used_order_id) REFERENCES orders(id)');
            DB::statement('ALTER TABLE coupons ADD CONSTRAINT coupons_earned_order_fk FOREIGN KEY (earned_order_id) REFERENCES orders(id)');
            DB::statement('ALTER TABLE reviews ADD CONSTRAINT reviews_order_fk FOREIGN KEY (order_id) REFERENCES orders(id)');
        } else {
            $this->sqliteReviews(true);
        }
    }

    // SQLite cannot add a foreign key in place. Rebuild only an empty, isolated
    // test table and preserve the T07 checks and both named indexes.
    private function sqliteReviews(bool $withOrder): void
    {
        $link = $withOrder ? 'REFERENCES orders(id)' : '';
        Schema::drop('reviews');
        DB::statement(<<<SQL
            CREATE TABLE reviews (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                restaurant_id BIGINT NOT NULL REFERENCES restaurants(id),
                user_id BIGINT NOT NULL REFERENCES users(id),
                order_id BIGINT NOT NULL UNIQUE CHECK (order_id > 0) {$link},
                rating SMALLINT NOT NULL CHECK (rating BETWEEN 1 AND 5),
                text TEXT NULL, created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
            )
            SQL);
        DB::statement('CREATE INDEX reviews_restaurant_newest ON reviews (restaurant_id, created_at DESC, id DESC)');
        DB::statement('CREATE INDEX reviews_user ON reviews (user_id)');
    }

    public function down(): void
    {
        $postgres = $this->postgres();
        if (! DB::connection()->pretending() && (DB::table('reviews')->exists() || DB::table('orders')->exists() || DB::table('coupons')->exists())) {
            throw new RuntimeException('Refusing to remove populated order or coupon storage.');
        }
        if ($postgres) {
            DB::statement('ALTER TABLE reviews DROP CONSTRAINT reviews_order_fk');
            DB::statement('ALTER TABLE coupons DROP CONSTRAINT coupons_used_order_fk, DROP CONSTRAINT coupons_earned_order_fk');
        } else {
            $this->sqliteReviews(false);
        }
        Schema::drop('order_items');
        Schema::drop('orders');
        Schema::drop('coupons');
    }
};
