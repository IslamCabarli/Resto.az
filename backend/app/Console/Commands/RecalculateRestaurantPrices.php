<?php

namespace App\Console\Commands;

use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;

final class RecalculateRestaurantPrices extends Command
{
    protected $signature = 'restaurants:recalc-prices';

    protected $description = 'Rebuild integer per-person budgets from available menu items';

    public function handle(): int
    {
        $checked = $changed = 0;
        DB::table('restaurants')->select('id')->chunkById(200, function ($rows) use (&$checked, &$changed): void {
            $checked += $rows->count();
            $changed += DB::transaction(function () use ($rows): int {
                $stored = DB::table('restaurants')->whereIn('id', $rows->pluck('id'))
                    ->orderBy('id')->lockForUpdate()->pluck('avg_price_per_person_minor', 'id');
                $budgets = DB::table('restaurant_menu_budgets')->whereIn('restaurant_id', $stored->keys())
                    ->pluck('budget', 'restaurant_id');
                $count = 0;
                foreach ($stored as $id => $current) {
                    $budget = (int) $budgets->get($id, 0);
                    if ((int) $current !== $budget) {
                        $count += DB::table('restaurants')->where('id', $id)
                            ->update(['avg_price_per_person_minor' => $budget]);
                    }
                }

                return $count;
            }, 3);
        });
        $this->info("Checked {$checked} restaurants; updated {$changed} budgets.");

        return self::SUCCESS;
    }
}
