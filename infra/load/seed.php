<?php

// CLI-only fixture for a new, internal Docker network. No HTTP entry point.
use App\Models\User;
use Database\Seeders\RestaurantDemoSeeder;
use Illuminate\Contracts\Console\Kernel;
use Illuminate\Support\Facades\DB;

if (PHP_SAPI !== 'cli' || ! defined('STDOUT') || stream_isatty(STDOUT)) {
    exit(2);
}

try {
    require '/app/vendor/autoload.php';
    $app = require '/app/bootstrap/app.php';
    $app->make(Kernel::class)->bootstrap();
    $db = config('database.connections.pgsql');
    if (! $app->environment('local') || config('app.debug') || config('logging.default') !== 'null'
        || config('database.default') !== 'pgsql' || ! in_array($db['url'] ?? null, [null, ''], true)
        || config('otp.sms_driver') !== 'none' || config('push.driver') !== 'none'
        || $db['host'] !== 'db' || ! preg_match('/\Arestoload[0-9a-f]{16}\z/', $db['database'])
        || DB::selectOne('select current_database() as db')->db !== $db['database']
        || DB::table('restaurants')->exists() || DB::table('users')->exists() || DB::table('orders')->exists()) {
        exit(3);
    }
    require '/fixtures/RestaurantDemoCatalog.php';
    require '/fixtures/RestaurantDemoSeeder.php';
    (new RestaurantDemoSeeder)->run();
    $tables = DB::table('tables')->orderBy('id')->get(['restaurant_id', 'id'])->groupBy('restaurant_id');
    $clients = [];
    for ($i = 0; $i < 200; $i++) {
        // P05 rejects an anonymized identity at order creation. Only the
        // isolated, SMS-disabled fixture has these synthetic customer IDs.
        $user = User::create(['name' => 'Load fixture', 'locale' => 'az',
            'phone' => '+9941'.str_pad((string) $i, 8, '0', STR_PAD_LEFT),
        ]);
        $clients[] = $user->createToken('local-load', ['*'], now()->addMinutes(10))->plainTextToken;
    }
    // Only the runner consumes this pipe. Never log the fixture or HTTP headers.
    echo json_encode(compact('tables', 'clients'), JSON_THROW_ON_ERROR);
} catch (Throwable) {
    exit(4);
}
