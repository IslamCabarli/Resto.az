<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Auth\Access\AuthorizationException;
use Illuminate\Database\Eloquent\ModelNotFoundException;
use Illuminate\Database\Events\QueryExecuted;
use Illuminate\Database\QueryException;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Exceptions\HttpResponseException;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Lang;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Route;
use Illuminate\Testing\TestResponse;
use PDOException;
use PHPUnit\Framework\Attributes\DataProvider;
use RuntimeException;
use stdClass;
use Symfony\Component\HttpFoundation\Response;
use Symfony\Component\HttpKernel\Exception\ServiceUnavailableHttpException;
use Tests\TestCase;

class ApiBaseTest extends TestCase
{
    use RefreshDatabase;

    private const SECRET = 'private-db-password-token-+994501112233';

    protected function setUp(): void
    {
        parent::setUp();

        // Symfony's synthetic request defaults include en-us and browser Accept.
        // Explicitly remove those defaults so omitted headers are genuinely absent.
        $this->withServerVariables(['HTTP_ACCEPT' => null, 'HTTP_ACCEPT_LANGUAGE' => null]);

        // These routes exist only in this test application's memory.
        Route::middleware('api')->prefix('api/v1/_test')->group(function (): void {
            Route::get('/auth', fn () => ['data' => []])->middleware('auth');
            Route::post('/validate', fn (ApiBaseFormRequest $request) => response()->json([
                'data' => $request->validated(),
            ]));
            Route::get('/forbidden', function (): never {
                throw new AuthorizationException(self::SECRET);
            });
            Route::get('/model-missing', function (): never {
                throw (new ModelNotFoundException)->setModel(User::class, [self::SECRET]);
            });
            Route::get('/conflict', fn () => abort(409, self::SECRET));
            Route::get('/bad-request', fn () => abort(400, self::SECRET));
            Route::get('/teapot', fn () => abort(418, self::SECRET));
            Route::get('/server-error', function (): never {
                throw new RuntimeException(self::SECRET);
            });
            Route::get('/db-error', function (): never {
                throw new QueryException('private-connection', 'SELECT * FROM secret_table WHERE phone = ?', [self::SECRET], new PDOException(self::SECRET));
            });
            Route::get('/unavailable', function (): never {
                throw new ServiceUnavailableHttpException(17, self::SECRET);
            });
            Route::get('/throttled', fn () => ['data' => []])->middleware('throttle:1,1');
            Route::get('/locale-state', fn () => response()->json([
                'data' => [
                    'locale' => app()->getLocale(),
                    'fallback' => app()->getFallbackLocale(),
                ],
            ])->header('Vary', 'Origin'));
            Route::get('/http-response-error', function (): never {
                throw new HttpResponseException(response()->json(['private' => self::SECRET], 409, [
                    'Retry-After' => '8',
                    'X-Debug' => self::SECRET,
                ]));
            });
            Route::get('/http-response-success', function (): never {
                throw new HttpResponseException(response()->noContent());
            });
            Route::get('/custom-render', function (): never {
                throw new ApiBaseRenderedException(self::SECRET);
            });
        });
    }

    public function test_health_checks_the_real_configured_connection_and_has_the_exact_public_payload(): void
    {
        $this->assertSame('sqlite', DB::connection()->getDriverName());
        $queries = [];
        DB::listen(function (QueryExecuted $query) use (&$queries): void {
            $queries[] = [$query->connectionName, $query->sql];
        });

        $response = $this->get('/api/v1/health', ['Accept' => 'text/html']);

        $response->assertOk()
            ->assertContent('{"status":"ok"}')
            ->assertExactJson(['status' => 'ok'])
            ->assertHeader('Content-Type', 'application/json')
            ->assertHeader('Content-Language', 'az');
        $this->assertTrue($response->headers->hasCacheControlDirective('no-store'));
        $this->assertContains([config('database.default'), 'SELECT 1'], $queries);
        $this->assertSame(['Accept-Language'], $response->baseResponse->getVary());
    }

    public static function smokeEnvironments(): array
    {
        return [
            ['local', 'fake', 'local'],
            ['staging', 'fake', 'staging'],
            ['staging', 'none', null],
            ['production', 'fake', null],
            ['production', 'none', null],
            ['testing', 'fake', null],
        ];
    }

    #[DataProvider('smokeEnvironments')]
    public function test_health_signals_only_explicit_sandboxes(string $environment, string $driver, ?string $expected): void
    {
        $this->app['env'] = $environment;
        config(['payments.provider' => $driver]);
        try {
            $response = $this->getJson('/api/v1/health', ['X-Resto-Sandbox' => 'local'])
                ->assertOk()->assertExactJson(['status' => 'ok']);
            $this->assertSame($expected, $response->headers->get('X-Resto-Sandbox'));
            $this->assertTrue($response->headers->hasCacheControlDirective('no-store'));
        } finally {
            $this->app['env'] = 'testing';
        }
    }

    public function test_health_fails_safely_when_the_configured_database_really_cannot_connect(): void
    {
        config(['app.debug' => true]);
        $previousConnection = config('database.default');
        config([
            'database.default' => 'health_unavailable',
            'database.connections.health_unavailable' => [
                'driver' => 'sqlite',
                'database' => sys_get_temp_dir().'/resto-missing-'.bin2hex(random_bytes(12)).'/'.self::SECRET.'.sqlite',
                'prefix' => '',
            ],
        ]);

        try {
            $response = $this->get('/api/v1/health', ['Accept-Language' => 'ru-RU']);
        } finally {
            // Only this temporary test connection is removed; the SQLite test
            // transaction and actual development DB/cache are left untouched.
            DB::purge('health_unavailable');
            config(['database.default' => $previousConnection]);
        }

        $this->assertApiError($response, 503, 'service_unavailable', 'ru');
        $response->assertJsonMissingPath('status');
        $this->assertStringNotContainsString('sqlite', $response->getContent());
        $this->assertStringNotContainsString('resto-missing', $response->getContent());
    }

    #[DataProvider('acceptHeaders')]
    public function test_api_routing_404_is_json_regardless_of_accept(array $headers): void
    {
        $this->assertApiError($this->get('/api/v1/not-implemented', $headers), 404, 'not_found');
        $this->assertApiError($this->get('/api', $headers), 404, 'not_found');
    }

    /** @return array<string, array{array<string, string>}> */
    public static function acceptHeaders(): array
    {
        return [
            'absent' => [[]],
            'html' => [['Accept' => 'text/html']],
            'json' => [['Accept' => 'application/json']],
        ];
    }

    #[DataProvider('exceptionCases')]
    public function test_api_exceptions_have_safe_shapes_and_correct_statuses(string $path, int $status, string $code): void
    {
        config(['app.debug' => true]);

        foreach (self::acceptHeaders() as [$headers]) {
            $this->assertApiError($this->get('/api/v1/_test/'.$path, $headers), $status, $code);
        }
    }

    /** @return array<string, array{string, int, string}> */
    public static function exceptionCases(): array
    {
        return [
            // Real native auth middleware; no Sanctum or login route is installed.
            'auth middleware' => ['auth', 401, 'unauthenticated'],
            'authorization exception' => ['forbidden', 403, 'forbidden'],
            'model not found' => ['model-missing', 404, 'not_found'],
            'conflict' => ['conflict', 409, 'conflict'],
            'bad request' => ['bad-request', 400, 'bad_request'],
            'generic HTTP error' => ['teapot', 418, 'http_error'],
            'runtime failure' => ['server-error', 500, 'server_error'],
            'database failure' => ['db-error', 500, 'server_error'],
            'service failure' => ['unavailable', 503, 'service_unavailable'],
        ];
    }

    public function test_method_not_allowed_preserves_allow_header_and_localizes_before_route_matching(): void
    {
        $response = $this->post('/api/v1/health', [], [
            'Accept' => 'text/html',
            'Accept-Language' => 'ru-RU',
        ]);

        $this->assertApiError($response, 405, 'method_not_allowed', 'ru');
        $this->assertSame(['GET', 'HEAD'], array_map('trim', explode(',', $response->headers->get('Allow'))));
    }

    public function test_native_throttle_preserves_retry_after_and_rate_limit_headers(): void
    {
        $this->assertSame('array', config('cache.default'));
        $headers = ['Accept' => 'text/html', 'Accept-Language' => 'en-GB'];
        $this->get('/api/v1/_test/throttled', $headers)->assertOk();

        $response = $this->get('/api/v1/_test/throttled', $headers);

        $this->assertApiError($response, 429, 'rate_limited', 'en');
        $this->assertTrue(ctype_digit($response->headers->get('Retry-After')));
        $this->assertGreaterThan(0, (int) $response->headers->get('Retry-After'));
        $this->assertLessThanOrEqual(60, (int) $response->headers->get('Retry-After'));
        $response->assertHeader('X-RateLimit-Limit', '1')->assertHeader('X-RateLimit-Remaining', '0');
    }

    public function test_safe_protocol_headers_are_preserved_but_debug_headers_are_not(): void
    {
        Route::get('api/v1/_test/protocol-headers', fn () => abort(401, self::SECRET, [
            'WWW-Authenticate' => 'Bearer realm="api"',
            'Vary' => 'Origin',
            'X-Debug' => self::SECRET,
        ]));
        $response = $this->get('/api/v1/_test/protocol-headers');

        $this->assertApiError($response, 401, 'unauthenticated');
        $response->assertHeader('WWW-Authenticate', 'Bearer realm="api"')->assertHeaderMissing('X-Debug');
        $this->assertSame(['Origin', 'Accept-Language'], $response->baseResponse->getVary());
    }

    public function test_service_unavailable_keeps_its_retry_after_header(): void
    {
        $response = $this->get('/api/v1/_test/unavailable');

        $this->assertApiError($response, 503, 'service_unavailable');
        $response->assertHeader('Retry-After', '17');
    }

    public function test_http_response_exception_uses_its_response_status_not_a_fake_500(): void
    {
        $response = $this->get('/api/v1/_test/http-response-error');

        $this->assertApiError($response, 409, 'conflict');
        $response->assertHeader('Retry-After', '8')->assertHeaderMissing('X-Debug');
        $this->get('/api/v1/_test/http-response-success')->assertNoContent();
    }

    public function test_native_final_response_hook_also_redacts_exceptions_with_custom_render_methods(): void
    {
        config(['app.debug' => true]);
        $response = $this->get('/api/v1/_test/custom-render', ['Accept-Language' => 'en']);

        $this->assertApiError($response, 503, 'service_unavailable', 'en');
        $response->assertHeader('Retry-After', '11')->assertHeaderMissing('X-Debug');
    }

    public function test_reportable_api_exceptions_log_only_a_fixed_message_and_safe_classification(): void
    {
        config(['app.debug' => true]);
        Log::spy();
        Route::post('api/v1/_test/log-redaction', function (): never {
            throw new RuntimeException(self::SECRET);
        });

        $response = $this->post('/api/v1/_test/log-redaction', [
            'phone' => '+994501112233',
            'token' => self::SECRET,
            'password' => self::SECRET,
        ], ['Authorization' => 'Bearer '.self::SECRET]);

        $this->assertApiError($response, 500, 'server_error');
        Log::shouldHaveReceived('error')->once()->with('API request failed.', [
            'code' => 'server_error',
            'status' => 500,
        ]);
        Log::shouldNotHaveReceived('log');
    }

    #[DataProvider('acceptHeaders')]
    public function test_real_form_request_validation_errors_are_an_object_of_message_arrays_regardless_of_accept(array $headers): void
    {
        $response = $this->post('/api/v1/_test/validate', [], $headers);

        $this->assertApiError($response, 422, 'validation_failed', 'az', ['name', 'quantity', 'code', 'choice']);
        $response->assertJsonPath('errors.name', ['Ad sahəsi mütləqdir.']);
    }

    #[DataProvider('localizedRequiredMessages')]
    public function test_real_form_request_required_messages_are_localized(string $locale, string $message): void
    {
        $response = $this->post('/api/v1/_test/validate', [], ['Accept-Language' => $locale]);

        $this->assertApiError($response, 422, 'validation_failed', $locale, ['name', 'quantity', 'code', 'choice']);
        $response->assertJsonPath('errors.name', [$message]);
    }

    /** @return array<string, array{string, string}> */
    public static function localizedRequiredMessages(): array
    {
        return [
            'az' => ['az', 'Ad sahəsi mütləqdir.'],
            'en' => ['en', 'The name field is required.'],
            'ru' => ['ru', 'Поле «Имя» обязательно.'],
        ];
    }

    #[DataProvider('localizedValidationCases')]
    public function test_common_form_request_rules_are_localized_without_echoing_submitted_values(string $locale, string $field, mixed $value, string $rule, array $replacements): void
    {
        $data = ['name' => 'Murad', 'quantity' => 2, 'code' => 'AZE', 'choice' => 'az'];
        $data[$field] = $value;
        $response = $this->post('/api/v1/_test/validate', $data, [
            'Accept' => 'text/html',
            'Accept-Language' => $locale,
        ]);

        $this->assertApiError($response, 422, 'validation_failed', $locale, [$field]);
        $attribute = Lang::get('validation.attributes.'.$field, [], $locale);
        $attribute = str_starts_with($attribute, 'validation.') ? $field : $attribute;
        $message = Lang::get('validation.'.$rule, ['attribute' => $attribute, ...$replacements], $locale);
        $response->assertJsonPath('errors.'.$field, [$message]);
        $this->assertStringNotContainsString('validation.', $response->getContent());

        if ($locale !== 'en') {
            $this->assertNotSame(Lang::get('validation.'.$rule, ['attribute' => $attribute, ...$replacements], 'en'), $message);
        }
    }

    /** @return iterable<string, array{string, string, mixed, string, array<string, int>}> */
    public static function localizedValidationCases(): iterable
    {
        $cases = [
            'string' => ['name', [self::SECRET], 'string', []],
            'integer' => ['quantity', self::SECRET, 'integer', []],
            'string minimum' => ['name', 'ab', 'min.string', ['min' => 3]],
            'string maximum' => ['name', self::SECRET, 'max.string', ['max' => 10]],
            'integer minimum' => ['quantity', 0, 'min.numeric', ['min' => 1]],
            'integer maximum' => ['quantity', 6, 'max.numeric', ['max' => 5]],
            'regex' => ['code', self::SECRET, 'regex', []],
            'in' => ['choice', self::SECRET, 'in', []],
        ];

        foreach (['az', 'en', 'ru'] as $locale) {
            foreach ($cases as $name => $case) {
                yield $locale.' '.$name => [$locale, ...$case];
            }
        }
    }

    public function test_valid_form_request_data_is_not_mistaken_for_an_error(): void
    {
        $data = ['name' => 'Murad', 'quantity' => 2, 'code' => 'AZE', 'choice' => 'az'];

        $this->post('/api/v1/_test/validate', $data)->assertOk()->assertExactJson(['data' => $data]);
    }

    #[DataProvider('languageHeaders')]
    public function test_locale_negotiation_applies_to_matched_routes_and_routing_errors_even_with_old_env_defaults(?string $header, string $locale): void
    {
        app()->setLocale('en');
        app()->setFallbackLocale('en');
        $headers = $header === null ? [] : ['Accept-Language' => $header];

        $response = $this->get('/api/v1/_test/locale-state', $headers);

        $response->assertOk()->assertExactJson(['data' => ['locale' => $locale, 'fallback' => 'az']])
            ->assertHeader('Content-Language', $locale);
        $this->assertSame(['Origin', 'Accept-Language'], $response->baseResponse->getVary());
        $this->assertSame('en', app()->getLocale());
        $this->assertSame('en', app()->getFallbackLocale());
        $this->assertApiError($this->get('/api/v1/missing', $headers), 404, 'not_found', $locale);
    }

    /** @return array<string, array{?string, string}> */
    public static function languageHeaders(): array
    {
        return [
            'missing' => [null, 'az'],
            'empty' => ['', 'az'],
            'unsupported' => ['fr-FR,de;q=0.8', 'az'],
            'az region' => ['az-AZ', 'az'],
            'English region' => ['EN-us', 'en'],
            'Russian region' => ['ru-RU', 'ru'],
            'script and region' => ['az-Latn-AZ', 'az'],
            'weighted' => ['en-US;q=0.2, ru-RU;q=0.9, az;q=0.4', 'ru'],
            'unsupported first' => ['fr;q=1, en-GB;q=0.7, ru;q=0.3', 'en'],
            'equal weights keep order' => ['en;q=0.8, ru;q=0.8', 'en'],
            'zero excluded' => ['ru;q=0, en;q=0.7', 'en'],
            'all zero fallback' => ['en;q=0, ru;q=0', 'az'],
            'invalid quality ignored' => ['ru;q=2, en;q=0.5', 'en'],
            'malformed quality ignored' => ['ru;q=bogus', 'az'],
            'partial numeric quality ignored' => ['ru;q=0.9bad, en;q=0.5', 'en'],
            'wildcard fallback' => ['*', 'az'],
            'unsafe locale ignored' => ['../../ru, en;q=0.5', 'en'],
            'unsupported underscore ignored' => ['en_US', 'az'],
        ];
    }

    public function test_locale_and_validation_do_not_bleed_between_consecutive_requests(): void
    {
        app()->setLocale('en');
        app()->setFallbackLocale('en');

        foreach (['ru' => 'ru', 'en-US' => 'en', '' => 'az', 'fr' => 'az', 'az-AZ' => 'az'] as $header => $locale) {
            $response = $this->get('/api/v1/_test/locale-state', ['Accept-Language' => $header]);
            $response->assertJsonPath('data.locale', $locale)->assertJsonPath('data.fallback', 'az');
            $this->assertSame('en', app()->getLocale());
            $this->assertSame('en', app()->getFallbackLocale());
        }

        $this->post('/api/v1/_test/validate', [], ['Accept-Language' => 'ru'])
            ->assertJsonPath('errors.name', ['Поле «Имя» обязательно.']);
        $this->post('/api/v1/_test/validate', [])
            ->assertJsonPath('errors.name', ['Ad sahəsi mütləqdir.']);
        $this->assertSame('en', app()->getLocale());
        $this->assertSame('en', app()->getFallbackLocale());
    }

    public function test_api_translation_fallback_is_az_even_if_the_existing_env_uses_en(): void
    {
        app()->setLocale('en');
        app()->setFallbackLocale('en');
        Lang::addLines(['api.test_fallback' => 'Ehtiyat mətn.'], 'az');
        Route::get('api/v1/_test/translation-fallback', fn () => ['data' => __('api.test_fallback')]);

        $this->get('/api/v1/_test/translation-fallback', ['Accept-Language' => 'ru'])
            ->assertOk()->assertExactJson(['data' => 'Ehtiyat mətn.']);
        $this->assertSame('en', app()->getFallbackLocale());
    }

    public function test_normal_non_api_html_and_existing_web_health_routes_are_unchanged(): void
    {
        $this->get('/')->assertOk()->assertViewIs('welcome');
        $this->get('/up')->assertOk();
        $response = $this->get('/ordinary-missing', ['Accept' => 'text/html', 'Accept-Language' => 'ru']);

        $response->assertNotFound()->assertHeaderMissing('Content-Language');
        $this->assertStringStartsWith('text/html', $response->headers->get('Content-Type'));
        $this->assertNotContains('Accept-Language', $response->baseResponse->getVary());
    }

    /** @param array<int, string> $fields */
    private function assertApiError(TestResponse $response, int $status, string $code, string $locale = 'az', array $fields = []): void
    {
        $response->assertStatus($status)
            ->assertHeader('Content-Type', 'application/json')
            ->assertHeader('Content-Language', $locale);
        $body = json_decode($response->getContent(), false, 512, JSON_THROW_ON_ERROR);
        $this->assertInstanceOf(stdClass::class, $body);
        $this->assertSame(['code', 'message', 'errors'], array_keys(get_object_vars($body)));
        $this->assertSame($code, $body->code);
        $this->assertIsString($body->message);
        $this->assertNotSame('', $body->message);
        $this->assertSame(Lang::get('api.'.$code, [], $locale, false), $body->message);
        $this->assertInstanceOf(stdClass::class, $body->errors);
        $this->assertSame($fields, array_keys(get_object_vars($body->errors)));

        foreach (get_object_vars($body->errors) as $messages) {
            $this->assertIsArray($messages);
            $this->assertNotEmpty($messages);

            foreach ($messages as $message) {
                $this->assertIsString($message);
            }
        }

        $this->assertSame(1, count(array_filter($response->baseResponse->getVary(), fn (string $header) => strtolower($header) === 'accept-language')));
        $this->assertStringContainsString('no-store', $response->headers->get('Cache-Control'));
        $this->assertStringNotContainsString(self::SECRET, $response->getContent());
        $this->assertStringNotContainsString('SQLSTATE', $response->getContent());
        $this->assertStringNotContainsString('secret_table', $response->getContent());
        $this->assertStringNotContainsString('private-connection', $response->getContent());
    }
}

// Genuine Laravel FormRequest resolution, validation and exceptions, not hand-built
// JSON pretending to be a validation response. All fixtures stay test-only.
class ApiBaseFormRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'name' => ['bail', 'required', 'string', 'min:3', 'max:10'],
            'quantity' => ['bail', 'required', 'integer', 'min:1', 'max:5'],
            'code' => ['bail', 'required', 'string', 'regex:/^[A-Z]{3}$/'],
            'choice' => ['bail', 'required', 'string', 'in:az,en,ru'],
        ];
    }
}

class ApiBaseRenderedException extends RuntimeException
{
    public function render(): Response
    {
        return new JsonResponse(['private' => $this->getMessage()], 503, [
            'Retry-After' => '11',
            'X-Debug' => $this->getMessage(),
        ]);
    }
}
