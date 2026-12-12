<?php

namespace Tests\Feature;

use App\Enums\UserRole;
use App\Models\User;
use Carbon\CarbonImmutable;
use Database\Seeders\AuthDemoSeeder;
use Database\Seeders\DatabaseSeeder;
use Database\Seeders\RestaurantDemoCatalog;
use Database\Seeders\RestaurantDemoSeeder;
use Illuminate\Database\Seeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use LogicException;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class RestaurantDemoSeederTest extends TestCase
{
    use RefreshDatabase;

    private const COUNTS = [
        'restaurants' => 5,
        'restaurant_translations' => 15,
        'cuisines' => 1,
        'cuisine_translations' => 3,
        'cuisine_restaurant' => 5,
        'menu_categories' => 20,
        'menu_category_translations' => 60,
        'menu_items' => 140,
        'menu_item_translations' => 420,
        'discounts' => 15,
        'tables' => 30,
        'restaurant_staff' => 5,
        'users' => 6,
        'otp_codes' => 0,
        'personal_access_tokens' => 0,
    ];

    protected function beforeRefreshingDatabase(): void
    {
        // Fail before RefreshDatabase can invoke migrate:fresh on any target.
        $this->assertTrue(app()->environment('testing'));
        $this->assertSame('sqlite', config('database.default'));
        $this->assertSame(':memory:', config('database.connections.sqlite.database'));
        $url = config('database.connections.sqlite.url');
        $this->assertTrue($url === null || $url === '');
        $this->assertSame('array', config('cache.default'));
    }

    protected function setUp(): void
    {
        // RefreshDatabase runs migrations while APP_ENV is still testing. Only
        // then may a test opt into local seeding; never migrate local SQLite.
        parent::setUp();
        $this->assertSame('testing', $this->app->environment());
        $this->assertSame('sqlite', DB::connection()->getDriverName());
        $this->assertSame(':memory:', config('database.connections.sqlite.database'));
        $this->assertSame('array', config('cache.default'));
        $this->travelTo(CarbonImmutable::parse('2026-12-12 12:00:00 UTC'));
    }

    public function test_complete_fictional_catalog_has_translations_integer_budgets_tables_staff_and_no_credentials_or_claims(): void
    {
        Log::spy();
        $this->local();
        $this->runSeeder(DatabaseSeeder::class);
        $this->assertCounts();

        $admin = User::query()->where('role', UserRole::Admin)->sole();
        $this->assertTrue($admin->phone === '+994500000001', 'The synthetic admin identity must be preserved.');
        $this->assertSame('Demo admin', $admin->name);
        $this->assertNull($admin->restaurant_id);
        $this->assertSame(0, DB::table('users')->whereNotNull('email')->count());
        $this->assertSame(0, DB::table('users')->whereNotNull('password')->count());
        $this->assertSame(0, DB::table('users')->whereNotNull('remember_token')->count());
        $this->assertSame(0, DB::table('users')->whereNotNull('email_verified_at')->count());
        $this->assertSame(0, DB::table('users')->where('name', 'Test User')->count());
        $this->assertSame(0, DB::table('restaurants')->whereNotNull('cover_image_url')->count());
        $this->assertSame(0, DB::table('menu_items')->whereNotNull('image_url')->count());
        $this->assertSame(20, DB::table('menu_items')->where('is_available', false)->count());

        foreach (RestaurantDemoCatalog::restaurants() as $index => $definition) {
            $restaurant = DB::table('restaurants')->where('slug', $definition['slug'])->sole();
            $this->assertStringStartsWith('demo-', $restaurant->slug);
            $this->assertSame('active', $restaurant->status);
            $this->assertTrue((float) $restaurant->lat >= 40.30 && (float) $restaurant->lat <= 40.50);
            $this->assertTrue((float) $restaurant->lng >= 49.70 && (float) $restaurant->lng <= 50.00);
            $this->assertEquals(0, $restaurant->rating);
            $this->assertSame(0, $restaurant->reviews_count);
            $translations = DB::table('restaurant_translations')->where('restaurant_id', $restaurant->id)->get();
            $this->assertLocales($translations->pluck('locale')->all());
            foreach ($translations as $translation) {
                $this->assertNotSame('', $translation->name);
                $this->assertNotSame('', $translation->description);
                $this->assertNotSame('', $translation->address);
            }
            $english = $translations->firstWhere('locale', 'en');
            $this->assertStringContainsString('fictional', $english->description);
            $this->assertStringContainsString('Not a real venue or partner', $english->description);
            $this->assertStringContainsString('not a real address', $english->address);

            $categories = DB::table('menu_categories')->where('restaurant_id', $restaurant->id)->orderBy('sort')->get();
            $this->assertSame(['starter', 'main', 'drink', 'dessert'], $categories->pluck('kind')->all());
            $itemCount = 0;
            $budget = 0;
            foreach ($categories as $category) {
                $categoryTranslations = DB::table('menu_category_translations')->where('category_id', $category->id)->get();
                $this->assertLocales($categoryTranslations->pluck('locale')->all());
                foreach ($categoryTranslations as $translation) {
                    $this->assertNotSame('', $translation->name);
                }
                $items = DB::table('menu_items')->where('category_id', $category->id)->get();
                $this->assertCount(7, $items);
                $itemCount += $items->count();
                foreach ($items as $item) {
                    $this->assertIsInt($item->price_minor);
                    $this->assertGreaterThan(0, $item->price_minor);
                    $this->assertTrue(in_array($item->is_available, [0, 1], true));
                    $itemTranslations = DB::table('menu_item_translations')->where('item_id', $item->id)->get();
                    $this->assertLocales($itemTranslations->pluck('locale')->all());
                    foreach ($itemTranslations as $translation) {
                        $this->assertNotSame('', $translation->name);
                        $this->assertNotSame('', $translation->description);
                    }
                }
                // Exact master recipe: sum integer averages of available starter,
                // main and drink items; no dessert, discount, float or SQL AVG.
                if (in_array($category->kind, ['starter', 'main', 'drink'], true)) {
                    $available = $items->filter(fn (object $item): bool => (bool) $item->is_available);
                    $sum = $available->reduce(fn (int $total, object $item): int => $total + $item->price_minor, 0);
                    $budget += $available->isEmpty() ? 0 : intdiv($sum, $available->count());
                }
            }
            $this->assertGreaterThanOrEqual(25, $itemCount);
            $this->assertSame($budget, $restaurant->avg_price_per_person_minor);
            $this->assertSame(2670 + $index * 150, $budget);

            $tables = DB::table('tables')->where('restaurant_id', $restaurant->id)->orderBy('number')->get();
            $this->assertSame(range(1, 6), $tables->pluck('number')->all());
            foreach ($tables as $table) {
                // Boolean assertions avoid ever dumping QR values on failure.
                $this->assertTrue(is_string($table->qr_token) && preg_match('/\A[0-9a-f]{32}\z/', $table->qr_token) === 1, 'Expected a CSPRNG QR token.');
            }
            $staff = User::query()->where('restaurant_id', $restaurant->id)->sole();
            $this->assertSame(UserRole::Staff, $staff->role);
            $this->assertSame($definition['staff_name'], $staff->name);
            $this->assertSame('az', $staff->locale);
            $this->assertTrue($staff->phone === $definition['phone'], 'Synthetic staff identity mismatch.');
            $membership = DB::table('restaurant_staff')->where('user_id', $staff->id)->sole();
            $this->assertSame($restaurant->id, $membership->restaurant_id);
            $this->assertSame('kitchen', $membership->role);
            $this->assertSame(1, DB::table('cuisine_restaurant')->where('restaurant_id', $restaurant->id)->count());
        }
        $this->assertSame(30, DB::table('tables')->distinct()->count('qr_token'));
        $this->assertLocales(DB::table('cuisine_translations')->pluck('locale')->all());
        foreach (DB::table('cuisine_translations')->get() as $translation) {
            $this->assertNotSame('', $translation->name);
        }
        $this->assertNoLogs();
    }

    public function test_overlapping_active_demo_discounts_support_max_percent_without_stacking(): void
    {
        $this->local();
        $this->runSeeder(DatabaseSeeder::class);
        foreach (DB::table('restaurants')->get() as $restaurant) {
            $discounts = DB::table('discounts')->where('restaurant_id', $restaurant->id)->get();
            $this->assertCount(3, $discounts);
            foreach ($discounts as $discount) {
                $this->assertIsInt($discount->percent);
                $this->assertGreaterThanOrEqual(1, $discount->percent);
                $this->assertLessThanOrEqual(90, $discount->percent);
                $this->assertTrue(CarbonImmutable::parse($discount->starts_at)->lessThanOrEqualTo(now()));
                $this->assertTrue(CarbonImmutable::parse($discount->ends_at)->greaterThanOrEqualTo(now()));
                $owner = DB::table('menu_items')->join('menu_categories', 'menu_categories.id', '=', 'menu_items.category_id')
                    ->where('menu_items.id', $discount->menu_item_id)->value('menu_categories.restaurant_id');
                $this->assertSame($restaurant->id, $owner);
            }
            $mainItem = DB::table('menu_items')->join('menu_categories', 'menu_categories.id', '=', 'menu_items.category_id')
                ->where('menu_categories.restaurant_id', $restaurant->id)->where('menu_categories.kind', 'main')
                ->where('menu_items.sort', 1)->select('menu_items.*')->sole();
            $percents = $discounts->where('menu_item_id', $mainItem->id)->pluck('percent')->sort()->values()->all();
            $this->assertSame([10, 20], $percents);
            $effectivePrice = intdiv($mainItem->price_minor * (100 - max($percents)) + 50, 100);
            $this->assertIsInt($effectivePrice);
            $this->assertGreaterThan(intdiv($mainItem->price_minor * 70 + 50, 100), $effectivePrice);
        }
    }

    public function test_two_immediate_runs_and_a_later_run_preserve_exact_counts_ids_qr_dates_and_timestamps(): void
    {
        $this->local();
        $this->runSeeder(DatabaseSeeder::class);
        $before = $this->snapshot();
        $this->runSeeder(DatabaseSeeder::class);
        $this->assertSame($before, $this->snapshot(), 'Immediate repeat must preserve every stored value.');
        $this->assertCounts();
        $this->travel(1)->hours();
        $this->runSeeder(DatabaseSeeder::class);
        $this->assertSame($before, $this->snapshot(), 'Repeat must not churn timestamps, QR tokens or discount dates.');
        $this->assertCounts();
    }

    #[DataProvider('nonlocalSeeders')]
    public function test_all_demo_entry_points_refuse_nonlocal_environments_before_writes(string $environment, string $seeder): void
    {
        $before = $this->snapshot();
        $this->app->detectEnvironment(fn (): string => $environment);
        try {
            $this->runSeeder($seeder);
            $this->fail('Expected the local-only seed guard.');
        } catch (LogicException $exception) {
            $this->assertStringContainsString('local-only', $exception->getMessage());
        }
        $this->assertSame($before, $this->snapshot(), 'Nonlocal seeding must not write anything.');
    }

    public static function nonlocalSeeders(): array
    {
        $cases = [];
        foreach (['testing', 'staging', 'production', 'development', 'test', 'LOCAL', 'local-preview', ''] as $environment) {
            foreach ([AuthDemoSeeder::class, RestaurantDemoSeeder::class, DatabaseSeeder::class] as $seeder) {
                $cases[$environment.' '.$seeder] = [$environment, $seeder];
            }
        }

        return $cases;
    }

    public function test_combined_seeding_preserves_existing_admin_phone_guest_and_unrelated_account_without_promotion(): void
    {
        $existing = User::forceCreate(['phone' => '+994500000001', 'name' => 'Existing guest', 'role' => UserRole::Guest]);
        $other = User::forceCreate(['name' => 'Unrelated guest', 'locale' => 'ru', 'role' => UserRole::Guest]);
        // Compare persisted rows both times, including nullable DB defaults that
        // are absent from a just-created model's in-memory attribute bag.
        $before = hash('sha256', serialize([$existing->fresh()->getAttributes(), $other->fresh()->getAttributes()]));
        $this->local();
        $this->runSeeder(DatabaseSeeder::class);
        $this->assertSame($before, hash('sha256', serialize([$existing->fresh()->getAttributes(), $other->fresh()->getAttributes()])));
        $this->assertDatabaseCount('users', 7);
        $this->assertSame(0, User::query()->where('role', UserRole::Admin)->count());
        $this->assertDatabaseCount('restaurants', 5);
        $this->assertDatabaseCount('restaurant_staff', 5);
    }

    #[DataProvider('incompatibleStaffRoles')]
    public function test_staff_phone_collision_rolls_back_combined_auth_and_catalog_without_promotion_or_reassignment(UserRole $role): void
    {
        $restaurantId = $role === UserRole::Staff ? $this->unrelatedRestaurant() : null;
        $definitions = RestaurantDemoCatalog::restaurants();
        User::forceCreate([
            'phone' => $definitions[4]['phone'], 'name' => 'Existing account', 'locale' => 'ru',
            'role' => $role, 'restaurant_id' => $restaurantId,
        ]);
        $before = $this->snapshot();
        $this->local();
        $this->assertCollision(DatabaseSeeder::class);
        $this->assertSame($before, $this->snapshot(), 'A late staff collision must roll back the admin and all earlier venues.');
        $this->assertSame(0, DB::table('users')->where('phone', '+994500000001')->count());
    }

    public static function incompatibleStaffRoles(): array
    {
        return ['guest' => [UserRole::Guest], 'admin' => [UserRole::Admin], 'foreign staff' => [UserRole::Staff]];
    }

    public function test_reserved_parent_slug_collision_is_not_treated_as_demo_identity(): void
    {
        $last = RestaurantDemoCatalog::restaurants()[4];
        $this->unrelatedRestaurant($last['slug']);
        $before = $this->snapshot();
        $this->local();
        $this->assertCollision(DatabaseSeeder::class);
        $this->assertSame($before, $this->snapshot(), 'A slug collision must not overwrite the venue or leave partial seeds.');
    }

    public function test_reserved_cuisine_code_collision_preserves_existing_cuisine_and_rolls_back_admin(): void
    {
        $id = DB::table('cuisines')->insertGetId(['code' => RestaurantDemoCatalog::cuisine()['code']]);
        DB::table('cuisine_translations')->insert(['cuisine_id' => $id, 'locale' => 'en', 'name' => 'Existing cuisine']);
        $before = $this->snapshot();
        $this->local();
        $this->assertCollision(DatabaseSeeder::class);
        $this->assertSame($before, $this->snapshot());
    }

    #[DataProvider('editedContent')]
    public function test_modified_demo_content_is_never_silently_overwritten(string $table, array $keyColumns, string $column, mixed $value): void
    {
        $this->local();
        $this->runSeeder(DatabaseSeeder::class);
        $row = DB::table($table)->first();
        $key = [];
        foreach ($keyColumns as $keyColumn) {
            $key[$keyColumn] = $row->{$keyColumn};
        }
        DB::table($table)->where($key)->update([$column => $value]);
        $before = $this->snapshot();
        $this->assertCollision(DatabaseSeeder::class);
        $this->assertSame($before, $this->snapshot(), 'Edited content must remain untouched after safe refusal.');
    }

    public static function editedContent(): array
    {
        return [
            'restaurant translation' => ['restaurant_translations', ['restaurant_id', 'locale'], 'description', 'Local edit'],
            'cuisine translation' => ['cuisine_translations', ['cuisine_id', 'locale'], 'name', 'Local edit'],
            'category translation' => ['menu_category_translations', ['category_id', 'locale'], 'name', 'Local edit'],
            'item translation' => ['menu_item_translations', ['item_id', 'locale'], 'description', 'Local edit'],
            'category kind' => ['menu_categories', ['id'], 'kind', 'other'],
            'item price' => ['menu_items', ['id'], 'price_minor', 9999],
        ];
    }

    public function test_existing_matching_staff_without_membership_is_not_given_new_privileges(): void
    {
        $this->local();
        $this->runSeeder(DatabaseSeeder::class);
        $membership = DB::table('restaurant_staff')->first();
        // Intentional fixture mutation: the seeder itself must never delete rows.
        DB::table('restaurant_staff')->where('user_id', $membership->user_id)->delete();
        $before = $this->snapshot();
        $this->assertCollision(DatabaseSeeder::class);
        $this->assertSame($before, $this->snapshot());
    }

    public function test_direct_restaurant_seeding_is_atomic_does_not_create_admin_and_preserves_unrelated_data(): void
    {
        $id = $this->unrelatedRestaurant();
        $cuisineId = DB::table('cuisines')->insertGetId(['code' => 'unrelated-local-cuisine']);
        DB::table('cuisine_translations')->insert(['cuisine_id' => $cuisineId, 'locale' => 'az', 'name' => 'Yerli sınaq']);
        DB::table('restaurant_translations')->insert([
            'restaurant_id' => $id, 'locale' => 'en', 'name' => 'Unrelated local fixture',
            'description' => 'Unrelated local fixture', 'address' => 'Invented address',
        ]);
        $unrelatedBefore = hash('sha256', serialize([
            DB::table('restaurants')->where('id', $id)->sole(),
            DB::table('restaurant_translations')->where('restaurant_id', $id)->get(),
            DB::table('cuisine_translations')->where('cuisine_id', $cuisineId)->get(),
        ]));
        $this->local();
        $this->runSeeder(RestaurantDemoSeeder::class);
        $this->runSeeder(RestaurantDemoSeeder::class);
        $this->assertSame(0, User::query()->where('role', UserRole::Admin)->count());
        $this->assertDatabaseCount('users', 5);
        $this->assertDatabaseCount('restaurants', 6);
        $this->assertDatabaseCount('cuisines', 2);
        $this->assertSame($unrelatedBefore, hash('sha256', serialize([
            DB::table('restaurants')->where('id', $id)->sole(),
            DB::table('restaurant_translations')->where('restaurant_id', $id)->get(),
            DB::table('cuisine_translations')->where('cuisine_id', $cuisineId)->get(),
        ])));
    }

    public function test_direct_restaurant_staff_collision_also_rolls_back_all_catalog_rows(): void
    {
        User::forceCreate(['phone' => RestaurantDemoCatalog::restaurants()[4]['phone'], 'name' => 'Existing guest']);
        $before = $this->snapshot();
        $this->local();
        $this->assertCollision(RestaurantDemoSeeder::class);
        $this->assertSame($before, $this->snapshot());
    }

    private function local(): void
    {
        $this->app->detectEnvironment(fn (): string => 'local');
    }

    /** @param class-string<Seeder> $class */
    private function runSeeder(string $class): void
    {
        $seeder = new $class;
        $seeder->setContainer($this->app);
        $seeder->__invoke();
    }

    private function assertCounts(): void
    {
        foreach (self::COUNTS as $table => $count) {
            $this->assertDatabaseCount($table, $count);
        }
    }

    private function assertLocales(array $locales): void
    {
        sort($locales);
        $this->assertSame(['az', 'en', 'ru'], $locales);
    }

    private function assertCollision(string $seeder): void
    {
        Log::spy();
        try {
            $this->runSeeder($seeder);
            $this->fail('Expected a safe demo seed collision.');
        } catch (LogicException $exception) {
            $this->assertSame('Demo seed collision; existing data was left unchanged.', $exception->getMessage());
            $this->assertNull($exception->getPrevious(), 'Raw SQL bindings must not be chained to a safe collision.');
        }
        $this->assertNoLogs();
    }

    private function assertNoLogs(): void
    {
        foreach (['info', 'debug', 'error', 'warning', 'notice', 'critical', 'alert', 'emergency', 'log'] as $method) {
            Log::shouldNotHaveReceived($method);
        }
    }

    /** Hash all values, including IDs, QR tokens and dates, without failure dumps. */
    private function snapshot(): string
    {
        $snapshot = [];
        foreach (array_keys(self::COUNTS) as $table) {
            $rows = DB::table($table)->get()->map(function (object $row): string {
                $values = (array) $row;
                ksort($values);

                return json_encode($values, JSON_THROW_ON_ERROR);
            })->all();
            sort($rows);
            $snapshot[$table] = $rows;
        }

        return hash('sha256', json_encode($snapshot, JSON_THROW_ON_ERROR));
    }

    private function unrelatedRestaurant(string $slug = 'unrelated-local-fixture'): int
    {
        return DB::table('restaurants')->insertGetId([
            'slug' => $slug, 'status' => 'draft', 'lat' => 40.4, 'lng' => 49.9,
            'phone' => RestaurantDemoCatalog::restaurants()[4]['phone'],
            'cover_image_url' => null, 'avg_price_per_person_minor' => 0, 'rating' => 0, 'reviews_count' => 0,
            'created_at' => now(), 'updated_at' => now(),
        ]);
    }
}
