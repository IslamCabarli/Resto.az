<?php

namespace Tests\Feature;

use App\Enums\MenuCategoryKind;
use App\Enums\RestaurantStaffRole;
use App\Enums\RestaurantStatus;
use App\Enums\UserRole;
use App\Models\Cuisine;
use App\Models\DiningTable;
use App\Models\Discount;
use App\Models\MenuCategory;
use App\Models\MenuItem;
use App\Models\Restaurant;
use App\Models\RestaurantStaff;
use App\Models\User;
use Carbon\CarbonInterface;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\QueryException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use LogicException;
use Mockery;
use PHPUnit\Framework\Attributes\DataProvider;
use RuntimeException;
use Tests\TestCase;

class RestaurantSchemaTest extends TestCase
{
    use RefreshDatabase;

    private const MIGRATIONS = [
        '2026_12_12_000001_create_restaurant_catalog_tables.php',
        '2026_12_12_000002_create_restaurant_menu_tables.php',
        '2026_12_12_000003_create_restaurant_tables_and_staff.php',
        '2026_12_12_000004_add_restaurant_foreign_key_to_users_table.php',
    ];

    protected function beforeRefreshingDatabase(): void
    {
        // Guard BEFORE RefreshDatabase can perform any migration work.
        $this->assertTrue(app()->environment('testing'));
        $this->assertSame('sqlite', config('database.default'));
        $this->assertSame(':memory:', config('database.connections.sqlite.database'));
        $this->assertEmpty(config('database.connections.sqlite.url'));
        $url = config('database.connections.sqlite.url');
        $this->assertTrue($url === null || $url === '');
        $this->assertSame('array', config('cache.default'));
        $this->assertSame('sqlite', DB::connection()->getDriverName());
    }

    public function test_schema_has_only_the_specified_columns_and_no_invented_translation_or_pivot_ids(): void
    {
        $expected = [
            'restaurants' => ['id', 'slug', 'status', 'lat', 'lng', 'phone', 'cover_image_url', 'avg_price_per_person_minor', 'rating', 'reviews_count', 'created_at', 'updated_at'],
            'restaurant_translations' => ['restaurant_id', 'locale', 'name', 'description', 'address'],
            'cuisines' => ['id', 'code'],
            'cuisine_translations' => ['cuisine_id', 'locale', 'name'],
            'cuisine_restaurant' => ['cuisine_id', 'restaurant_id'],
            'menu_categories' => ['id', 'restaurant_id', 'kind', 'sort'],
            'menu_category_translations' => ['category_id', 'locale', 'name'],
            'menu_items' => ['id', 'category_id', 'price_minor', 'is_available', 'image_url', 'sort', 'is_archived', 'version'],
            'menu_item_audits' => ['id', 'restaurant_id', 'menu_item_id', 'user_id', 'action', 'version', 'before', 'after', 'created_at'],
            'menu_item_translations' => ['item_id', 'locale', 'name', 'description'],
            'discounts' => ['id', 'restaurant_id', 'menu_item_id', 'percent', 'starts_at', 'ends_at'],
            'tables' => ['id', 'restaurant_id', 'number', 'qr_token'],
            'restaurant_staff' => ['restaurant_id', 'user_id', 'role'],
        ];

        foreach ($expected as $table => $columns) {
            $this->assertSame($columns, Schema::getColumnListing($table), $table);
        }

        $this->assertSame(1, (int) DB::scalar('PRAGMA foreign_keys'));
        $this->assertFalse(Schema::hasColumn('restaurants', 'location'));
        $this->assertFalse(Schema::hasTable('dining_tables'));
        $this->assertTrue(Schema::hasColumns('users', ['email', 'password', 'remember_token', 'phone', 'locale', 'role', 'restaurant_id']));
    }

    public function test_natural_uniques_and_foreign_key_indexes_are_present(): void
    {
        foreach ([
            ['restaurants', ['slug']],
            ['restaurant_translations', ['restaurant_id', 'locale']],
            ['cuisines', ['code']],
            ['cuisine_translations', ['cuisine_id', 'locale']],
            ['cuisine_restaurant', ['cuisine_id', 'restaurant_id']],
            ['menu_category_translations', ['category_id', 'locale']],
            ['menu_item_translations', ['item_id', 'locale']],
            ['menu_item_audits', ['menu_item_id', 'version']],
            ['tables', ['qr_token']],
            ['tables', ['restaurant_id', 'number']],
            ['restaurant_staff', ['restaurant_id', 'user_id']],
        ] as [$table, $columns]) {
            $this->assertTrue(collect(Schema::getIndexes($table))->contains(
                fn (array $index) => $index['unique'] && $index['columns'] === $columns
            ), $table.' unique '.implode(',', $columns));
        }

        foreach ([
            'restaurant_translations' => ['restaurant_id'],
            'cuisine_translations' => ['cuisine_id'],
            'cuisine_restaurant' => ['cuisine_id', 'restaurant_id'],
            'menu_categories' => ['restaurant_id'],
            'menu_category_translations' => ['category_id'],
            'menu_items' => ['category_id'],
            'menu_item_audits' => ['restaurant_id', 'menu_item_id', 'user_id'],
            'menu_item_translations' => ['item_id'],
            'discounts' => ['restaurant_id', 'menu_item_id'],
            'tables' => ['restaurant_id'],
            'restaurant_staff' => ['restaurant_id', 'user_id'],
            'users' => ['restaurant_id'],
        ] as $table => $columns) {
            foreach ($columns as $column) {
                $this->assertTrue(collect(Schema::getIndexes($table))->contains(
                    fn (array $index) => $index['columns'][0] === $column
                ), $table.'.'.$column.' indexed');
                $this->assertTrue(collect(Schema::getForeignKeys($table))->contains(
                    fn (array $foreign) => $foreign['columns'] === [$column]
                ), $table.'.'.$column.' foreign key');
            }
        }
    }

    #[DataProvider('translationParents')]
    public function test_translation_save_refresh_key_change_and_delete_never_touch_sibling_locales(string $parentClass): void
    {
        $parent = $parentClass::factory()->create();
        $az = $parent->translations()->create($this->translationAttributes($parentClass, 'az', 'Original AZ'));
        $ru = $parent->translations()->create($this->translationAttributes($parentClass, 'ru', 'Original RU'));

        $az->update(['name' => 'Updated AZ']);
        $this->assertSame('Updated AZ', $az->refresh()->name);
        $this->assertSame('Original RU', $ru->refresh()->name);

        $az->update(['locale' => 'en', 'name' => 'Moved EN']);
        $this->assertSame('en', $az->refresh()->locale);
        $this->assertSame('Moved EN', $az->name);
        $this->assertSame('Original RU', $ru->refresh()->name);
        $this->assertFalse($parent->translations()->where('locale', 'az')->exists());

        $az->delete();
        $this->assertSame(1, $parent->translations()->count());
        $this->assertSame('Original RU', $ru->refresh()->name);
    }

    #[DataProvider('translationParents')]
    public function test_partially_selected_translation_cannot_save_by_parent_only(string $parentClass): void
    {
        $parent = $parentClass::factory()->create();
        $translation = $parent->translations()->create($this->translationAttributes($parentClass, 'az', 'AZ'));
        $partial = $parent->translations()->select([$translation->getKeyName(), 'name'])->firstOrFail();
        $this->expectException(LogicException::class);
        $partial->update(['name' => 'Unsafe']);
    }

    #[DataProvider('translationParents')]
    public function test_duplicate_parent_locale_is_rejected(string $parentClass): void
    {
        $parent = $parentClass::factory()->create();
        $attributes = $this->translationAttributes($parentClass, 'az', 'AZ');
        $parent->translations()->create($attributes);
        $this->expectException(QueryException::class);
        $parent->translations()->create($attributes);
    }

    public static function translationParents(): array
    {
        return [
            'restaurant' => [Restaurant::class],
            'cuisine' => [Cuisine::class],
            'category' => [MenuCategory::class],
            'item' => [MenuItem::class],
        ];
    }

    #[DataProvider('invalidDomains')]
    public function test_database_rejects_invalid_domains_even_without_model_events(string $table, string $column, mixed $value): void
    {
        $this->catalogGraph();
        $this->expectException(QueryException::class);
        DB::table($table)->update([$column => $value]);
    }

    public static function invalidDomains(): array
    {
        return [
            'restaurant status' => ['restaurants', 'status', 'deleted'],
            'latitude below' => ['restaurants', 'lat', -90.01],
            'latitude above' => ['restaurants', 'lat', 90.01],
            'longitude below' => ['restaurants', 'lng', -180.01],
            'longitude above' => ['restaurants', 'lng', 180.01],
            'negative budget' => ['restaurants', 'avg_price_per_person_minor', -1],
            'negative count' => ['restaurants', 'reviews_count', -1],
            'negative rating' => ['restaurants', 'rating', -0.01],
            'rating above five' => ['restaurants', 'rating', 5.01],
            'category kind' => ['menu_categories', 'kind', 'breakfast'],
            'negative item price' => ['menu_items', 'price_minor', -1],
            'invalid availability' => ['menu_items', 'is_available', 2],
            'zero discount' => ['discounts', 'percent', 0],
            'excess discount' => ['discounts', 'percent', 91],
            'staff role' => ['restaurant_staff', 'role', 'admin'],
            'restaurant locale' => ['restaurant_translations', 'locale', 'de'],
            'cuisine locale' => ['cuisine_translations', 'locale', 'de'],
            'category locale' => ['menu_category_translations', 'locale', 'de'],
            'item locale' => ['menu_item_translations', 'locale', 'de'],
        ];
    }

    #[DataProvider('foreignKeyColumns')]
    public function test_orphan_foreign_keys_are_rejected(string $table, string $column): void
    {
        $this->catalogGraph();
        $this->expectException(QueryException::class);
        DB::table($table)->update([$column => 999999999]);
    }

    public static function foreignKeyColumns(): array
    {
        return [
            ['restaurant_translations', 'restaurant_id'],
            ['cuisine_translations', 'cuisine_id'],
            ['cuisine_restaurant', 'cuisine_id'],
            ['cuisine_restaurant', 'restaurant_id'],
            ['menu_categories', 'restaurant_id'],
            ['menu_category_translations', 'category_id'],
            ['menu_items', 'category_id'],
            ['menu_item_translations', 'item_id'],
            ['discounts', 'restaurant_id'],
            ['discounts', 'menu_item_id'],
            ['tables', 'restaurant_id'],
            ['restaurant_staff', 'restaurant_id'],
            ['restaurant_staff', 'user_id'],
            ['users', 'restaurant_id'],
        ];
    }

    public function test_same_table_number_is_allowed_across_restaurants_but_not_within_one(): void
    {
        $table = DiningTable::factory()->create(['number' => 1]);
        DiningTable::factory()->create(['number' => 1]);
        $this->expectException(QueryException::class);
        DiningTable::factory()->create(['restaurant_id' => $table->restaurant_id, 'number' => 1]);
    }

    public function test_qr_tokens_are_globally_unique(): void
    {
        $table = DiningTable::factory()->create();
        $this->expectException(QueryException::class);
        DiningTable::factory()->create(['qr_token' => $table->qr_token]);
    }

    #[DataProvider('uniqueTables')]
    public function test_catalog_and_pivot_uniques_are_enforced(string $table): void
    {
        $this->catalogGraph();
        $row = (array) DB::table($table)->first();
        unset($row['id']);
        $this->expectException(QueryException::class);
        DB::table($table)->insert($row);
    }

    public static function uniqueTables(): array
    {
        return [['restaurants'], ['cuisines'], ['cuisine_restaurant'], ['restaurant_staff']];
    }

    public function test_factories_relationships_and_casts_match_the_shared_model_interface(): void
    {
        [$restaurant, $cuisine, $category, $item, $discount, $table, $user] = $this->catalogGraph();

        $this->assertSame(RestaurantStatus::Active, $restaurant->status);
        $this->assertSame(MenuCategoryKind::Main, $category->kind);
        $this->assertSame(RestaurantStaffRole::Kitchen, $restaurant->staffUsers()->sole()->pivot->role);
        $this->assertTrue($category->restaurant->is($restaurant));
        $this->assertTrue($item->category->is($category));
        $this->assertTrue($discount->restaurant->is($restaurant));
        $this->assertTrue($discount->menuItem->is($item));
        $this->assertTrue($table->restaurant->is($restaurant));
        $this->assertTrue($user->restaurant->is($restaurant));
        $this->assertTrue($user->staffRestaurants()->sole()->is($restaurant));
        $this->assertTrue($restaurant->cuisines()->sole()->is($cuisine));
        $this->assertTrue($cuisine->restaurants()->sole()->is($restaurant));
        $this->assertTrue($restaurant->menuCategories()->sole()->is($category));
        $this->assertTrue($restaurant->tables()->sole()->is($table));
        $this->assertTrue($restaurant->discounts()->sole()->is($discount));
        $this->assertTrue($category->items()->sole()->is($item));
        $this->assertTrue($item->discounts()->sole()->is($discount));
        $this->assertIsInt($item->price_minor);
        $this->assertIsInt($item->id);
        $this->assertIsInt($table->number);
        $this->assertIsInt($discount->percent);
        $this->assertIsInt($restaurant->avg_price_per_person_minor);
        $this->assertIsInt($restaurant->reviews_count);
        $this->assertIsBool($item->is_available);
        $this->assertInstanceOf(CarbonInterface::class, $discount->starts_at);
        $this->assertNull($restaurant->cover_image_url);
        $this->assertNull($item->image_url);
        $this->assertArrayNotHasKey('location', $restaurant->toArray());

        $standalone = Discount::factory()->create();
        $this->assertSame($standalone->restaurant_id, $standalone->menuItem->category->restaurant_id);
        $this->assertSame(1, User::query()->count(), 'Catalog factories never create accounts.');
    }

    public function test_staff_pivot_update_and_delete_use_the_pair_not_a_surrogate_id(): void
    {
        [$restaurant, , , , , , $user] = $this->catalogGraph();
        $other = User::factory()->create();
        $restaurant->staffUsers()->attach($other, ['role' => 'manager']);
        $pivot = RestaurantStaff::query()->where('restaurant_id', $restaurant->id)->where('user_id', $user->id)->sole();
        $pivot->update(['role' => RestaurantStaffRole::Owner]);
        $this->assertSame(RestaurantStaffRole::Owner, $pivot->refresh()->role);
        $this->assertSame('manager', DB::table('restaurant_staff')->where('user_id', $other->id)->value('role'));
        $pivot->delete();
        $this->assertSame($other->id, $restaurant->staffUsers()->sole()->id);
    }

    public function test_zero_minor_amounts_and_valid_coordinate_and_percent_boundaries_are_allowed(): void
    {
        $restaurant = Restaurant::factory()->create(['lat' => -90, 'lng' => -180, 'avg_price_per_person_minor' => 0]);
        $restaurant->update(['lat' => 90, 'lng' => 180]);
        $item = MenuItem::factory()->create(['price_minor' => 0, 'is_available' => false]);
        $discount = Discount::factory()->for($item, 'menuItem')->create(['percent' => 1]);
        $discount->update(['percent' => 90]);

        $this->assertSame(90.0, $restaurant->refresh()->lat);
        $this->assertSame(180.0, $restaurant->lng);
        $this->assertSame(0, $item->refresh()->price_minor);
        $this->assertFalse($item->is_available);
        $this->assertSame(90, $discount->refresh()->percent);
    }

    public function test_active_scopes_exclude_inactive_restaurants_and_include_both_discount_boundaries(): void
    {
        $at = $this->freezeSecond();
        $restaurant = Restaurant::factory()->create();
        Restaurant::factory()->create(['status' => RestaurantStatus::Draft]);
        Restaurant::factory()->create(['status' => RestaurantStatus::Suspended]);
        $this->assertSame([$restaurant->id], Restaurant::query()->active()->pluck('id')->all());

        $discount = Discount::factory()->create(['starts_at' => $at, 'ends_at' => $at, 'percent' => 90]);
        Discount::factory()->create(['starts_at' => $at->copy()->addSecond(), 'ends_at' => $at->copy()->addHour()]);
        Discount::factory()->create(['starts_at' => $at->copy()->subHour(), 'ends_at' => $at->copy()->subSecond()]);
        $this->assertSame([$discount->id], Discount::query()->active($at)->pluck('id')->all());
        $this->assertSame([], Discount::query()->active($at->copy()->addMicrosecond())->pluck('id')->all());
        $this->assertSame([], Discount::query()->active($at->copy()->subMicrosecond())->pluck('id')->all());
    }

    public function test_restaurant_deletion_cascades_catalog_children_but_preserves_users_and_cuisines(): void
    {
        [$restaurant, $cuisine, , , , , $user] = $this->catalogGraph();
        $restaurant->delete();
        foreach (['restaurant_translations', 'cuisine_restaurant', 'menu_categories', 'menu_category_translations', 'menu_items', 'menu_item_translations', 'discounts', 'tables', 'restaurant_staff'] as $table) {
            $this->assertDatabaseCount($table, 0);
        }
        $this->assertTrue($cuisine->fresh()->is($cuisine));
        $this->assertNull($user->refresh()->restaurant_id);
        $this->assertSame(UserRole::Guest, $user->role);
        $this->assertNotNull($user->email);
    }

    public function test_t05_rollback_preserves_all_user_columns_indexes_and_rows_and_can_reapply(): void
    {
        $restaurant = Restaurant::factory()->create();
        $user = User::factory()->create(['restaurant_id' => $restaurant->id]);
        $columns = Schema::getColumns('users');
        $indexes = Schema::getIndexes('users');
        $attributes = $user->getRawOriginal();

        $budgets = $this->migration('2026_12_19_000001_index_location_and_maintain_restaurant_budgets.php');
        $reviews = $this->migration('2026_12_19_000002_create_restaurant_reviews_table.php');
        $orders = $this->migration('2026_12_19_000003_create_customer_orders.php');
        $loyalty = $this->migration('2026_12_19_000004_create_loyalty_progress.php');
        $payments = $this->migration('2026_12_19_000005_create_sandbox_payments.php');
        $payments->down();
        $loyalty->down();
        $orders->down();
        $reviews->down();
        $budgets->down();
        $this->migration(self::MIGRATIONS[3])->down();
        // Prove the FK alone was removed: even existing user linkage is untouched.
        foreach (array_reverse(array_slice(self::MIGRATIONS, 0, 3)) as $file) {
            $this->migration($file)->down();
        }
        $this->assertSame($columns, Schema::getColumns('users'));
        $this->assertSame($indexes, Schema::getIndexes('users'));
        $this->assertEquals($attributes, (array) DB::table('users')->where('id', $user->id)->first());
        foreach (self::MIGRATIONS as $file) {
            $this->migration($file)->up();
            if ($file === self::MIGRATIONS[0]) {
                // Restore this synthetic parent before re-adding its FK. Migrations
                // must never silently clean or rewrite pre-existing user linkage.
                Restaurant::factory()->create(['id' => $restaurant->id]);
            }
        }
        $budgets->up();
        $reviews->up();
        $orders->up();
        $loyalty->up();
        $payments->up();
        $this->assertTrue(Schema::hasTable('restaurants'));
        $this->assertSame($indexes, Schema::getIndexes('users'));
        $this->assertSame($restaurant->id, $user->refresh()->restaurant_id);
    }

    public function test_postgresql_geography_sql_is_database_generated_without_executing_postgresql(): void
    {
        $sql = '';
        // Resolve/mock the schema facade before replacing its DB-manager dependency.
        Schema::shouldReceive('table')->once()->with('restaurants', Mockery::type('Closure'));
        Schema::shouldReceive('create')->times(4);
        DB::shouldReceive('getDriverName')->once()->andReturn('pgsql');
        DB::shouldReceive('statement')->once()->withArgs(function (string $statement) use (&$sql): bool {
            $sql = $statement;

            return true;
        })->andReturn(true);
        $this->migration(self::MIGRATIONS[0])->up();

        $this->assertStringContainsString('BIGSERIAL PRIMARY KEY', $sql);
        $this->assertStringContainsString('geography(Point,4326) GENERATED ALWAYS AS', $sql);
        $this->assertStringContainsString('ST_SetSRID(ST_MakePoint(lng, lat), 4326)::geography) STORED', $sql);
        $this->assertStringContainsString('price_per_person_minor INTEGER', $sql);
        $this->assertStringNotContainsString('GIST', $sql);
    }

    #[DataProvider('unsupportedDrivers')]
    public function test_catalog_fails_closed_for_unsupported_runtime_drivers(string $driver, string $environment): void
    {
        $this->app->detectEnvironment(fn () => $environment);
        Schema::shouldReceive('create')->never();
        DB::shouldReceive('getDriverName')->once()->andReturn($driver);
        DB::shouldReceive('statement')->never();
        $this->expectException(RuntimeException::class);
        $this->migration(self::MIGRATIONS[0])->up();
    }

    public static function unsupportedDrivers(): array
    {
        return [['mysql', 'testing'], ['sqlite', 'local'], ['sqlite', 'production']];
    }

    private function migration(string $file): Migration
    {
        return require database_path('migrations/'.$file);
    }

    private function translationAttributes(string $parentClass, string $locale, string $name): array
    {
        $attributes = ['locale' => $locale, 'name' => $name];
        if (in_array($parentClass, [Restaurant::class, MenuItem::class], true)) {
            $attributes['description'] = 'Synthetic description';
        }
        if ($parentClass === Restaurant::class) {
            $attributes['address'] = 'Synthetic address';
        }

        return $attributes;
    }

    private function catalogGraph(): array
    {
        $restaurant = Restaurant::factory()->create();
        $cuisine = Cuisine::factory()->create();
        $restaurant->cuisines()->attach($cuisine);
        $category = MenuCategory::factory()->for($restaurant)->create();
        $item = MenuItem::factory()->for($category, 'category')->create();
        $discount = Discount::factory()->for($item, 'menuItem')->for($restaurant)->create();
        $table = DiningTable::factory()->for($restaurant)->create();
        $user = User::factory()->create(['restaurant_id' => $restaurant->id]);
        $restaurant->staffUsers()->attach($user, ['role' => 'kitchen']);
        foreach ([$restaurant, $cuisine, $category, $item] as $parent) {
            $parent->translations()->create($this->translationAttributes($parent::class, 'az', 'AZ'));
        }

        return [$restaurant, $cuisine, $category, $item, $discount, $table, $user];
    }
}
