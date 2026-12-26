<?php

namespace App\Console\Commands;

use Database\Seeders\RestaurantDemoSeeder;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;
use Throwable;

final class PilotDemo extends Command
{
    protected $signature = 'pilot:demo';

    protected $description = 'Prepare one local fictional restaurant and export its private table PDF';

    public function handle(RestaurantDemoSeeder $seeder): int
    {
        if (! app()->environment('local') || ! config('tables.qr_base_url')) {
            $this->error('Requires local mode and an explicit QR origin.');

            return self::FAILURE;
        }
        try {
            $id = $seeder->pilot();
            $now = now();
            if (! DB::table('discounts')->where('restaurant_id', $id)->where('starts_at', '<=', $now)->where('ends_at', '>=', $now)->exists()) {
                $this->error('Existing demo discounts expired. Use a fresh isolated demo database.');

                return self::FAILURE;
            }
            $this->line('Local demo restaurant_id='.$id);

            return $this->call('tables:qr-pdf', ['restaurant' => $id]);
        } catch (Throwable) {
            $this->error('Demo preparation failed. Check collisions and private storage.');

            return self::FAILURE;
        }
    }
}
