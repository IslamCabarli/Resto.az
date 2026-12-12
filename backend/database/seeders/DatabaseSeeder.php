<?php

namespace Database\Seeders;

use Illuminate\Database\Console\Seeds\WithoutModelEvents;
use Illuminate\Database\QueryException;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use LogicException;

class DatabaseSeeder extends Seeder
{
    use WithoutModelEvents;

    /**
     * Seed the application's database.
     */
    public function run(): void
    {
        if (! app()->environment('local')) {
            throw new LogicException('Demo database seeding is local-only.');
        }

        try {
            DB::transaction(function (): void {
                $this->call([AuthDemoSeeder::class, RestaurantDemoSeeder::class]);
            });
        } catch (QueryException) {
            // Also redact SQL/bindings from an auth insert or outer commit failure.
            throw new LogicException('Demo seed collision; existing data was left unchanged.');
        }
    }
}
