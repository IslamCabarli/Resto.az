<?php

namespace Tests\Feature;

use App\Http\Middleware\ApiRequestLimit;
use App\Http\Middleware\SandboxPayments;
use Illuminate\Auth\Middleware\Authenticate;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Routing\Middleware\ThrottleRequests;
use Illuminate\Support\Facades\Route;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

final class RouteSecurityTest extends TestCase
{
    use RefreshDatabase;

    protected function beforeRefreshingDatabase(): void
    {
        $this->assertTrue(app()->environment('testing'));
        $this->assertSame('sqlite', config('database.default'));
        $this->assertSame(':memory:', config('database.connections.sqlite.database'));
        $this->assertContains(config('database.connections.sqlite.url'), [null, '']);
        $this->assertSame('array', config('cache.default'));
    }

    public function test_every_registered_route_has_a_budget_and_private_storage_is_not_served(): void
    {
        $api = 0;
        foreach (Route::getRoutes() as $route) {
            $classes = array_map(static fn (string $name) => explode(':', $name)[0], app('router')->gatherRouteMiddleware($route));
            $this->assertStringNotContainsString('storage/', $route->uri());
            if (str_starts_with($route->uri(), 'api/v1/') || $route->uri() === 'broadcasting/auth') {
                $api++;
                $this->assertContains(ApiRequestLimit::class, $classes, $route->uri());
                $limit = array_search(ApiRequestLimit::class, $classes, true);
                if (in_array(Authenticate::class, $classes, true)) {
                    $this->assertLessThan(array_search(Authenticate::class, $classes, true), $limit);
                }
                if (in_array(SandboxPayments::class, $classes, true)) {
                    $this->assertLessThan($limit, array_search(SandboxPayments::class, $classes, true));
                }
            } else {
                $this->assertContains(ThrottleRequests::class, $classes, $route->uri());
            }
        }
        // The 26th operation (fake completion) is registered only in local/staging.
        $this->assertSame(25, $api);
        $this->get('/storage/private.txt')->assertNotFound();
        $this->put('/storage/private.txt')->assertNotFound();
    }

    public static function otpRoutes(): array
    {
        return [['request'], ['verify']];
    }

    #[DataProvider('otpRoutes')]
    public function test_invalid_otp_bodies_count_before_validation_and_forwarded_headers_cannot_change_the_peer(string $action): void
    {
        $this->freezeTime();
        $url = '/api/v1/auth/otp/'.$action;
        $this->withServerVariables(['REMOTE_ADDR' => '192.0.2.7']);
        for ($i = 1; $i <= 30; $i++) {
            $this->postJson($url, [], ['X-Forwarded-For' => '198.51.100.'.$i])->assertUnprocessable();
        }
        $this->postJson($url, [], ['Forwarded' => 'for=203.0.113.9', 'Accept-Language' => 'ru'])
            ->assertTooManyRequests()->assertHeader('Retry-After', '60')->assertHeader('Content-Language', 'ru')
            ->assertJsonPath('code', 'rate_limited');
        $this->withServerVariables(['REMOTE_ADDR' => '192.0.2.8'])->postJson($url)->assertUnprocessable();
        $this->travel(61)->seconds();
        $this->withServerVariables(['REMOTE_ADDR' => '192.0.2.7'])->postJson($url)->assertUnprocessable();
        $this->assertDatabaseCount('otp_codes', 0);
    }

    public function test_health_head_and_get_share_a_budget_separate_from_catalog_and_invalid_auth_is_charged(): void
    {
        $this->freezeTime();
        for ($i = 0; $i < 120; $i++) {
            $this->getJson('/api/v1/health')->assertOk();
            $this->postJson('/broadcasting/auth')->assertUnauthorized();
        }
        $this->head('/api/v1/health')->assertTooManyRequests()->assertHeader('Retry-After', '60');
        $this->postJson('/broadcasting/auth')->assertTooManyRequests();
        $this->getJson('/api/v1/restaurants')->assertOk();
    }

    public function test_cors_is_opt_in_and_denies_cross_origin_credentials_and_unlisted_origins(): void
    {
        $url = '/api/v1/health';
        $allowed = 'https://client.example';
        $this->getJson($url, ['Origin' => $allowed])->assertHeaderMissing('Access-Control-Allow-Origin');
        config(['cors.paths' => ['api/*', 'broadcasting/auth'], 'cors.allowed_origins' => [$allowed]]);
        $this->getJson($url, ['Origin' => $allowed])->assertHeader('Access-Control-Allow-Origin', $allowed)
            ->assertHeaderMissing('Access-Control-Allow-Credentials');
        $wrong = 'https://client.example.invalid';
        $this->assertNotContains($this->getJson($url, ['Origin' => $wrong])->headers->get('Access-Control-Allow-Origin'), [$wrong, '*']);
        $this->options('/broadcasting/auth', [], ['Origin' => $allowed, 'Access-Control-Request-Method' => 'POST'])
            ->assertNoContent()->assertHeader('Access-Control-Allow-Origin', $allowed)
            ->assertHeaderMissing('Access-Control-Allow-Credentials');
    }
}
