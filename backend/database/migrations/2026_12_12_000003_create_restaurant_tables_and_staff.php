<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('tables', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('restaurant_id')->constrained()->cascadeOnDelete();
            $table->integer('number');
            $table->string('qr_token')->unique();
            $table->unique(['restaurant_id', 'number']);
        });

        Schema::create('restaurant_staff', function (Blueprint $table): void {
            $table->foreignId('restaurant_id')->constrained()->cascadeOnDelete();
            $table->foreignId('user_id')->index()->constrained()->cascadeOnDelete();
            $table->enum('role', ['owner', 'manager', 'kitchen']);
            $table->unique(['restaurant_id', 'user_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('restaurant_staff');
        Schema::dropIfExists('tables');
    }
};
