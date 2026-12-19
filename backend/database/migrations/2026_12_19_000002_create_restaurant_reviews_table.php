<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        $driver = DB::getDriverName();
        if ($driver !== 'pgsql' && ! ($driver === 'sqlite' && app()->environment('testing')
            && DB::connection()->getDatabaseName() === ':memory:'
            && in_array(config('database.connections.sqlite.url'), [null, ''], true))) {
            throw new RuntimeException('Review storage requires PostgreSQL outside isolated tests.');
        }
        $id = $driver === 'pgsql' ? 'BIGSERIAL PRIMARY KEY' : 'INTEGER PRIMARY KEY AUTOINCREMENT';
        // T08 creates orders and adds the order FK before any review writes (T13).
        DB::statement(<<<SQL
            CREATE TABLE reviews (
                id {$id},
                restaurant_id BIGINT NOT NULL REFERENCES restaurants(id),
                user_id BIGINT NOT NULL REFERENCES users(id),
                order_id BIGINT NOT NULL UNIQUE CHECK (order_id > 0),
                rating SMALLINT NOT NULL CHECK (rating BETWEEN 1 AND 5),
                text TEXT NULL,
                created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
            )
            SQL);
        DB::statement('CREATE INDEX reviews_restaurant_newest ON reviews (restaurant_id, created_at DESC, id DESC)');
        DB::statement('CREATE INDEX reviews_user ON reviews (user_id)');
    }

    public function down(): void
    {
        Schema::drop('reviews');
    }
};
