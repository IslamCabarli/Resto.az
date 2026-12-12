<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('users', function (Blueprint $table): void {
            // Nullable phone preserves legacy users; legacy email columns/indexes are retained.
            $table->string('phone', 13)->nullable()->unique();
            $table->string('locale', 2)->default('az');
            $table->enum('role', ['guest', 'staff', 'admin'])->default('guest');
            // T05 adds the restaurants parent and FK; do not create restaurants in T03.
            $table->unsignedBigInteger('restaurant_id')->nullable()->index();
            $table->string('name')->nullable()->change();
            $table->string('email')->nullable()->change();
            $table->string('password')->nullable()->change();
        });
    }

    public function down(): void
    {
        Schema::table('users', function (Blueprint $table): void {
            $table->dropUnique(['phone']);
            $table->dropIndex(['restaurant_id']);
            $table->dropColumn(['phone', 'locale', 'role', 'restaurant_id']);
            // Keep legacy fields nullable: restoring NOT NULL would reject native phone users.
        });
    }
};
