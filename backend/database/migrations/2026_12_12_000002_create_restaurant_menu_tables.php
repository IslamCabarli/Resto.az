<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        $driver = DB::getDriverName();

        if ($driver !== 'pgsql' && ! ($driver === 'sqlite' && app()->environment('testing'))) {
            throw new RuntimeException('Restaurant menus require PostgreSQL; SQLite is supported only for isolated tests.');
        }

        $id = $driver === 'pgsql' ? 'BIGSERIAL PRIMARY KEY' : 'INTEGER PRIMARY KEY AUTOINCREMENT';

        Schema::create('menu_categories', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('restaurant_id')->constrained()->cascadeOnDelete();
            $table->enum('kind', ['starter', 'main', 'drink', 'dessert', 'other']);
            $table->integer('sort')->default(0);
            $table->index(['restaurant_id', 'sort']);
        });

        Schema::create('menu_category_translations', function (Blueprint $table): void {
            $table->foreignId('category_id')->constrained('menu_categories')->cascadeOnDelete();
            $table->enum('locale', ['az', 'en', 'ru']);
            $table->string('name');
            $table->unique(['category_id', 'locale']);
        });

        DB::statement(<<<SQL
            CREATE TABLE menu_items (
                id {$id},
                category_id BIGINT NOT NULL REFERENCES menu_categories(id) ON DELETE CASCADE,
                price_minor INTEGER NOT NULL CHECK (price_minor >= 0),
                is_available BOOLEAN NOT NULL DEFAULT TRUE CHECK (is_available IN (TRUE, FALSE)),
                image_url VARCHAR(255) NULL,
                sort INTEGER NOT NULL DEFAULT 0
            )
            SQL);

        Schema::table('menu_items', function (Blueprint $table): void {
            $table->index(['category_id', 'sort']);
        });

        Schema::create('menu_item_translations', function (Blueprint $table): void {
            $table->foreignId('item_id')->constrained('menu_items')->cascadeOnDelete();
            $table->enum('locale', ['az', 'en', 'ru']);
            $table->string('name');
            $table->text('description');
            $table->unique(['item_id', 'locale']);
        });

        DB::statement(<<<SQL
            CREATE TABLE discounts (
                id {$id},
                restaurant_id BIGINT NOT NULL REFERENCES restaurants(id) ON DELETE CASCADE,
                menu_item_id BIGINT NOT NULL REFERENCES menu_items(id) ON DELETE CASCADE,
                percent INTEGER NOT NULL CHECK (percent BETWEEN 1 AND 90),
                starts_at TIMESTAMP NOT NULL,
                ends_at TIMESTAMP NOT NULL
            )
            SQL);

        Schema::table('discounts', function (Blueprint $table): void {
            $table->index(['restaurant_id', 'starts_at', 'ends_at']);
            $table->index(['menu_item_id', 'starts_at', 'ends_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('discounts');
        Schema::dropIfExists('menu_item_translations');
        Schema::dropIfExists('menu_items');
        Schema::dropIfExists('menu_category_translations');
        Schema::dropIfExists('menu_categories');
    }
};
