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
        throw new RuntimeException('Device storage requires PostgreSQL outside isolated tests.');
    }

    public function up(): void
    {
        $this->guard();
        Schema::create('push_devices', function (Blueprint $table): void {
            // Session revocation, logout and account deletion must also remove the destination.
            $table->foreignId('access_token_id')->primary()->constrained('personal_access_tokens')->cascadeOnDelete();
            $table->enum('platform', ['android', 'ios']);
            $table->char('fingerprint', 64)->unique();
            $table->text('encrypted_token');
            $table->timestamp('updated_at');
        });
    }

    public function down(): void
    {
        $this->guard();
        if (! DB::connection()->pretending() && DB::table('push_devices')->exists()) {
            throw new RuntimeException('Refusing to drop registered devices.');
        }
        Schema::drop('push_devices');
    }
};
