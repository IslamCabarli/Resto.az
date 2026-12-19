<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    private function postgres(): bool
    {
        if (DB::getDriverName() === 'pgsql') {
            return true;
        }
        if (app()->environment('testing') && DB::getDriverName() === 'sqlite'
            && DB::connection()->getDatabaseName() === ':memory:'
            && in_array(config('database.connections.sqlite.url'), [null, ''], true)) {
            return false;
        }

        throw new RuntimeException('Search requires PostgreSQL/PostGIS outside isolated tests.');
    }

    public function up(): void
    {
        $postgres = $this->postgres();
        if ($postgres) {
            // Three valid int32 prices can exceed an int32 budget.
            DB::statement('ALTER TABLE restaurants ALTER COLUMN avg_price_per_person_minor TYPE BIGINT');
            DB::statement('CREATE INDEX restaurants_location_gist ON restaurants USING gist (location)');
        }

        // SUM(int) and COUNT are integers on both targets. Truncate per pooled
        // kind, not per category; absent kinds contribute zero. No sale prices.
        DB::statement(<<<'SQL'
            CREATE VIEW restaurant_menu_budgets AS
            SELECT restaurant_id, CAST(SUM(kind_average) AS BIGINT) AS budget
            FROM (
                SELECT c.restaurant_id, c.kind, SUM(i.price_minor) / COUNT(*) AS kind_average
                FROM menu_categories c JOIN menu_items i ON i.category_id = c.id
                WHERE i.is_available AND c.kind IN ('starter', 'main', 'drink')
                GROUP BY c.restaurant_id, c.kind
            ) AS kinds GROUP BY restaurant_id
            SQL);

        if (! $postgres) {
            $this->sqliteTriggers();

            return;
        }

        // Run in the originating transaction, including raw/bulk writes. Lock
        // categories against concurrent moves, then parents in stable order.
        // Re-read aggregates AFTER acquiring the locks at READ COMMITTED.
        DB::unprepared(<<<'SQL'
            CREATE FUNCTION refresh_restaurant_budget() RETURNS trigger LANGUAGE plpgsql AS $$
            DECLARE
                parents bigint[];
                parent_id bigint;
                amount bigint;
            BEGIN
                IF TG_TABLE_NAME = 'menu_items' THEN
                    SELECT array_agg(restaurant_id) INTO parents FROM (
                        SELECT restaurant_id FROM menu_categories
                        WHERE id IN (OLD.category_id, NEW.category_id) ORDER BY id FOR SHARE
                    ) AS locked_categories;
                ELSE
                    parents := ARRAY[OLD.restaurant_id, NEW.restaurant_id];
                END IF;
                FOR parent_id IN SELECT id FROM restaurants WHERE id = ANY(parents)
                    ORDER BY id FOR NO KEY UPDATE
                LOOP
                    SELECT COALESCE((SELECT budget FROM restaurant_menu_budgets
                        WHERE restaurant_id = parent_id), 0) INTO amount;
                    UPDATE restaurants SET avg_price_per_person_minor = amount
                        WHERE id = parent_id AND avg_price_per_person_minor <> amount;
                END LOOP;
                RETURN NULL;
            END;
            $$
            SQL);
        DB::statement('CREATE TRIGGER menu_items_budget AFTER INSERT OR DELETE OR UPDATE OF category_id, price_minor, is_available ON menu_items FOR EACH ROW EXECUTE FUNCTION refresh_restaurant_budget()');
        DB::statement('CREATE TRIGGER menu_categories_budget AFTER DELETE OR UPDATE OF restaurant_id, kind ON menu_categories FOR EACH ROW EXECUTE FUNCTION refresh_restaurant_budget()');
    }

    private function sqliteTriggers(): void
    {
        foreach ($this->events() as $name => [$table, $event, $parents]) {
            DB::unprepared(<<<SQL
                CREATE TRIGGER {$name} AFTER {$event} ON {$table} BEGIN
                    UPDATE restaurants SET avg_price_per_person_minor = COALESCE(
                        (SELECT budget FROM restaurant_menu_budgets WHERE restaurant_id = restaurants.id), 0
                    ) WHERE id IN ({$parents});
                END
                SQL);
        }
    }

    private function events(): array
    {
        $category = 'SELECT restaurant_id FROM menu_categories WHERE id';

        return [
            'budget_item_insert' => ['menu_items', 'INSERT', $category.' = NEW.category_id'],
            'budget_item_delete' => ['menu_items', 'DELETE', $category.' = OLD.category_id'],
            'budget_item_update' => ['menu_items', 'UPDATE OF category_id, price_minor, is_available', $category.' IN (OLD.category_id, NEW.category_id)'],
            'budget_category_delete' => ['menu_categories', 'DELETE', 'OLD.restaurant_id'],
            'budget_category_update' => ['menu_categories', 'UPDATE OF restaurant_id, kind', 'OLD.restaurant_id, NEW.restaurant_id'],
        ];
    }

    public function down(): void
    {
        if ($this->postgres()) {
            // PostgreSQL rejects out-of-range conversions; never clamp or truncate.
            DB::statement('ALTER TABLE restaurants ALTER COLUMN avg_price_per_person_minor TYPE INTEGER');
            DB::statement('DROP TRIGGER menu_items_budget ON menu_items');
            DB::statement('DROP TRIGGER menu_categories_budget ON menu_categories');
            DB::statement('DROP FUNCTION refresh_restaurant_budget()');
            DB::statement('DROP INDEX restaurants_location_gist');
        } else {
            foreach (array_keys($this->events()) as $name) {
                DB::statement('DROP TRIGGER '.$name);
            }
        }
        DB::statement('DROP VIEW restaurant_menu_budgets');
    }
};
