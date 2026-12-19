<?php

namespace Tests\Unit;

use Illuminate\Support\Facades\DB;
use PHPUnit\Framework\AssertionFailedError;
use PHPUnit\Framework\Attributes\DataProvider;
use ReflectionMethod;
use Tests\Feature\CustomerOrderTest;
use Tests\Feature\KitchenChannelTest;
use Tests\Feature\LoyaltyTest;
use Tests\Feature\PaymentTest;
use Tests\Feature\RestaurantAdminTest;
use Tests\Feature\RestaurantBudgetTest;
use Tests\Feature\RestaurantCatalogTest;
use Tests\Feature\RestaurantContractTest;
use Tests\Feature\RestaurantDemoSeederTest;
use Tests\Feature\RestaurantReviewListTest;
use Tests\Feature\RestaurantReviewWriteTest;
use Tests\Feature\RestaurantSchemaTest;
use Tests\Feature\RestaurantSearchTest;
use Tests\Feature\StaffOrderTest;
use Tests\Feature\TableResolveTest;
use Tests\TestCase;

class RestaurantIsolationGuardTest extends TestCase
{
    #[DataProvider('unsafeConfigurations')]
    public function test_refresh_guard_rejects_unsafe_configuration_before_any_connection(string $class, string $kind): void
    {
        // This class deliberately does NOT use RefreshDatabase, and never calls
        // the target test's setUp/refreshDatabase. Invoke only its guard hook.
        $originalEnvironment = app()->environment();
        $original = config()->all();
        DB::shouldReceive('connection')->never();
        try {
            app()->detectEnvironment(fn () => 'testing');
            config([
                'database.default' => 'sqlite',
                'database.connections.sqlite.database' => ':memory:',
                'database.connections.sqlite.url' => null,
                'cache.default' => 'array',
            ]);
            match ($kind) {
                'environment' => app()->detectEnvironment(fn () => 'local'),
                'driver' => config(['database.default' => 'pgsql']),
                'file' => config(['database.connections.sqlite.database' => '/must-not-create.sqlite']),
                'url' => config(['database.connections.sqlite.url' => 'postgresql://guard.invalid/must-not-connect']),
                'zero-url' => config(['database.connections.sqlite.url' => '0']),
            };
            $method = array_values(array_filter(get_class_methods($class), fn (string $name) => str_starts_with($name, 'test_')))[0];
            $case = new $class($method);
            $hook = new ReflectionMethod($class, 'beforeRefreshingDatabase');
            $rejected = false;
            try {
                $hook->invoke($case);
            } catch (AssertionFailedError) {
                $rejected = true;
            }
            $this->assertTrue($rejected, 'Unsafe target must be refused before any refresh/connection.');
        } finally {
            config()->set($original);
            app()->detectEnvironment(fn () => $originalEnvironment);
        }
    }

    public static function unsafeConfigurations(): array
    {
        $cases = [];
        foreach ([RestaurantAdminTest::class, RestaurantSchemaTest::class, RestaurantDemoSeederTest::class, RestaurantCatalogTest::class, RestaurantContractTest::class, TableResolveTest::class, RestaurantSearchTest::class, RestaurantBudgetTest::class, RestaurantReviewListTest::class, RestaurantReviewWriteTest::class, CustomerOrderTest::class, LoyaltyTest::class, PaymentTest::class, KitchenChannelTest::class, StaffOrderTest::class] as $class) {
            foreach (['environment', 'driver', 'file', 'url', 'zero-url'] as $kind) {
                $cases[$class.' '.$kind] = [$class, $kind];
            }
        }

        return $cases;
    }
}
