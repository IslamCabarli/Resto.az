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
            throw new RuntimeException('Restaurant geography requires PostgreSQL; SQLite is supported only for isolated tests.');
        }

        $id = $driver === 'pgsql' ? 'BIGSERIAL PRIMARY KEY' : 'INTEGER PRIMARY KEY AUTOINCREMENT';
        // PostGIS's immutable point construction keeps bulk inserts and WithoutModelEvents safe.
        // No GIST index here: search indexing belongs to T06.
        $location = $driver === 'pgsql'
            ? 'location geography(Point,4326) GENERATED ALWAYS AS (ST_SetSRID(ST_MakePoint(lng, lat), 4326)::geography) STORED,'
            : '';

        // Inline CHECKs also protect isolated SQLite tests; PostgreSQL INTEGER is signed.
        DB::statement(<<<SQL
            CREATE TABLE restaurants (
                id {$id},
                slug VARCHAR(255) NOT NULL UNIQUE,
                status VARCHAR(255) NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'active', 'suspended')),
                lat DOUBLE PRECISION NOT NULL CHECK (lat BETWEEN -90 AND 90),
                lng DOUBLE PRECISION NOT NULL CHECK (lng BETWEEN -180 AND 180),
                {$location}
                phone VARCHAR(13) NOT NULL,
                cover_image_url VARCHAR(255) NULL,
                avg_price_per_person_minor INTEGER NOT NULL DEFAULT 0 CHECK (avg_price_per_person_minor >= 0),
                rating DECIMAL(3,2) NOT NULL DEFAULT 0 CHECK (rating BETWEEN 0 AND 5),
                reviews_count INTEGER NOT NULL DEFAULT 0 CHECK (reviews_count >= 0),
                created_at TIMESTAMP NULL,
                updated_at TIMESTAMP NULL
            )
            SQL);

        Schema::table('restaurants', function (Blueprint $table): void {
            $table->index('status');
        });

        Schema::create('restaurant_translations', function (Blueprint $table): void {
            $table->foreignId('restaurant_id')->constrained()->cascadeOnDelete();
            $table->enum('locale', ['az', 'en', 'ru']);
            $table->string('name');
            $table->text('description');
            $table->text('address');
            $table->unique(['restaurant_id', 'locale']);
        });

        Schema::create('cuisines', function (Blueprint $table): void {
            $table->id();
            $table->string('code')->unique();
        });

        Schema::create('cuisine_translations', function (Blueprint $table): void {
            $table->foreignId('cuisine_id')->constrained()->cascadeOnDelete();
            $table->enum('locale', ['az', 'en', 'ru']);
            $table->string('name');
            $table->unique(['cuisine_id', 'locale']);
        });

        Schema::create('cuisine_restaurant', function (Blueprint $table): void {
            $table->foreignId('cuisine_id')->constrained()->cascadeOnDelete();
            $table->foreignId('restaurant_id')->index()->constrained()->cascadeOnDelete();
            $table->unique(['cuisine_id', 'restaurant_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('cuisine_restaurant');
        Schema::dropIfExists('cuisine_translations');
        Schema::dropIfExists('cuisines');
        Schema::dropIfExists('restaurant_translations');
        Schema::dropIfExists('restaurants');
        // Never drop the shared PostGIS extension.
    }
};
