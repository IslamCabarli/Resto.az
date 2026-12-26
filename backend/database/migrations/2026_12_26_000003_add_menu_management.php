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
        throw new RuntimeException('Menu management requires PostgreSQL outside isolated tests.');
    }

    public function up(): void
    {
        $this->guard();
        Schema::table('menu_items', function (Blueprint $table): void {
            $table->boolean('is_archived')->default(false);
            $table->bigInteger('version')->default(1);
        });
        Schema::create('menu_item_audits', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('restaurant_id')->constrained()->restrictOnDelete();
            $table->foreignId('menu_item_id')->constrained()->restrictOnDelete();
            $table->foreignId('user_id')->constrained()->restrictOnDelete();
            $table->enum('action', ['create', 'update', 'archive']);
            $table->bigInteger('version');
            $table->json('before')->nullable();
            $table->json('after');
            $table->timestamp('created_at', 6);
            $table->unique(['menu_item_id', 'version']);
            $table->index(['restaurant_id', 'created_at']);
            $table->index('user_id');
        });
    }

    public function down(): void
    {
        $this->guard();
        if (! DB::connection()->pretending() && (DB::table('menu_item_audits')->exists()
            || DB::table('menu_items')->where('is_archived', true)->exists())) {
            throw new RuntimeException('Refusing to drop menu history.');
        }
        Schema::drop('menu_item_audits');
        Schema::table('menu_items', function (Blueprint $table): void {
            $table->dropColumn(['is_archived', 'version']);
        });
    }
};
