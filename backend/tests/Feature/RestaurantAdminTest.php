<?php

namespace Tests\Feature;

use App\Services\Restaurants\TableQrPdf;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\File;
use Tests\TestCase;

final class RestaurantAdminTest extends TestCase
{
    use RefreshDatabase;

    private string $directory;

    private string $source;

    private array $data;

    protected function beforeRefreshingDatabase(): void
    {
        $this->assertTrue(app()->environment('testing'));
        $this->assertSame('sqlite', config('database.default'));
        $this->assertSame(':memory:', config('database.connections.sqlite.database'));
        $this->assertContains(config('database.connections.sqlite.url'), [null, '']);
        $this->assertSame('array', config('cache.default'));
    }

    protected function setUp(): void
    {
        parent::setUp();
        $this->directory = sys_get_temp_dir().'/resto-print-'.bin2hex(random_bytes(12));
        $this->assertTrue(mkdir($this->directory, 0700));
        $this->beforeApplicationDestroyed(fn () => File::deleteDirectory($this->directory));
        app()->useStoragePath($this->directory);
        config(['tables.qr_base_url' => 'https://test.example']);
        $this->source = $this->directory.'/venue.json';
        $this->data = json_decode(file_get_contents(resource_path('examples/restaurant.json')), true, 24, JSON_THROW_ON_ERROR);
        $this->data['phone'] = '+994'.'5'.str_repeat('0', 8);
        $this->save($this->data);
    }

    public function test_pilot_is_local_only_and_keeps_table_codes_private_and_stable(): void
    {
        foreach (['staging', 'production'] as $environment) {
            $this->app->detectEnvironment(fn () => $environment);
            $this->artisan('pilot:demo')->assertFailed();
        }
        $this->assertDatabaseCount('restaurants', 0);
        $this->app->detectEnvironment(fn () => 'local');
        $this->assertSame(0, Artisan::call('pilot:demo'));
        $codes = DB::table('tables')->orderBy('id')->pluck('qr_token')->all();
        $this->assertCount(6, array_unique($codes));
        $this->assertSame(0, Artisan::call('pilot:demo'));
        $this->assertDatabaseCount('restaurants', 1);
        $this->assertDatabaseCount('menu_items', 28);
        $this->assertDatabaseCount('discounts', 3);
        $this->assertDatabaseCount('restaurant_staff', 1);
        $this->assertCount(2, glob(storage_path('app/restaurant-print/*.pdf')));
        foreach (DB::table('tables')->orderBy('id')->pluck('qr_token') as $i => $code) {
            $this->assertTrue(hash_equals($codes[$i], $code));
            $this->assertFalse(str_contains(Artisan::output(), $code));
        }
        $this->travel(32)->days();
        $this->artisan('pilot:demo')->assertFailed();
        $this->assertCount(2, glob(storage_path('app/restaurant-print/*.pdf')));
    }

    private function save(array $document): void
    {
        file_put_contents($this->source, json_encode($document, JSON_THROW_ON_ERROR | JSON_PRESERVE_ZERO_FRACTION));
    }

    private function create(): int
    {
        $this->artisan('restaurants:import', ['file' => $this->source])->assertSuccessful();

        return DB::table('restaurants')->where('slug', $this->data['slug'])->sole()->id;
    }

    public function test_check_then_create_with_real_menu_budget_and_no_staff_changes(): void
    {
        DB::table('cuisines')->insert(['code' => 'local']);
        $this->save(['cuisines' => ['local']] + $this->data);
        $this->artisan('restaurants:import', ['file' => $this->source, '--check' => true])->assertSuccessful();
        $this->assertDatabaseCount('restaurants', 0);
        $id = $this->create();
        $this->assertDatabaseCount('cuisine_restaurant', 1);
        $this->assertDatabaseCount('users', 0);
        $this->assertDatabaseCount('restaurant_staff', 0);
        $this->assertDatabaseCount('tables', 7);
        $this->assertDatabaseCount('menu_items', 4);
        $this->getJson('/api/v1/restaurants/'.$id, ['Accept-Language' => 'en'])->assertOk()
            ->assertJsonPath('data.name', 'Sample Kitchen')->assertJsonPath('data.avg_price_per_person_minor', 2500);
        $this->getJson('/api/v1/restaurants/'.$id.'/menu', ['Accept-Language' => 'en'])->assertOk()
            ->assertJsonPath('data.0.items.0.name', 'Salat')->assertJsonPath('data.1.items.0.name', 'Pilaf')
            ->assertJsonPath('data.1.items.0.price_minor', 1700)->assertJsonPath('data.1.items.1.is_available', false);
    }

    public function test_import_never_overwrites_and_never_rotates_table_tokens(): void
    {
        $this->create();
        $before = DB::table('tables')->orderBy('id')->pluck('qr_token')->all();
        $this->assertCount(7, array_unique($before));
        $this->assertTrue(collect($before)->every(fn ($value) => preg_match('/\A[0-9a-f]{32}\z/', $value) === 1));
        $this->data['categories'][0]['items'][0]['price_minor'] = 1;
        $this->save($this->data);
        $this->artisan('restaurants:import', ['file' => $this->source])->expectsOutput('Check existing slug.')->assertExitCode(2);
        $this->assertDatabaseCount('restaurants', 1);
        $this->assertDatabaseHas('menu_items', ['price_minor' => 550]);
        $this->assertTrue($before === DB::table('tables')->orderBy('id')->pluck('qr_token')->all());
    }

    public function test_invalid_documents_are_rejected_without_partial_writes_or_sensitive_output(): void
    {
        foreach ([['tables', [3, 3]], ['tables', [0]], ['tables', ['5']], ['tables', range(1, 201)], ['tables', []],
            ['slug', 'bad!'], ['lat', 91], ['lng', '40'], ['cuisines', ['missing']], ['phone', 'bad'],
            ['role', 'admin'], ['qr_token', 'forbidden'], ['categories.0.kind', 'bad'], ['categories.0.items', []],
            ['categories.0.items.0.price_minor', -1], ['categories.0.items.0.price_minor', 1.0], ['categories.0.items.0.price_minor', '100'],
            ['categories.0.items.0.price_minor', 2147483648], ['categories.0.items.0.is_available', 1],
            ['translations.az.name', '  '], ['translations.fr', []], ['translations.az.address', null]] as [$field,$value]) {
            $document = $this->data;
            data_set($document, $field, $value);
            $this->save($document);
            $this->assertSame(2, Artisan::call('restaurants:import', ['file' => $this->source]), $field);
            $this->assertFalse(str_contains(Artisan::output(), $this->data['phone']));
        }
        foreach (['{', str_repeat(' ', 1048577), '[]'] as $body) {
            file_put_contents($this->source, $body);
            $this->artisan('restaurants:import', ['file' => $this->source])->assertExitCode(2);
        }
        $this->assertDatabaseCount('restaurants', 0);
    }

    public function test_failure_at_last_table_rolls_back_catalog_and_hides_database_error(): void
    {
        DB::statement("CREATE TRIGGER fail_last BEFORE INSERT ON tables WHEN NEW.number=7 BEGIN SELECT RAISE(ABORT,'private fixture'); END");
        $this->assertSame(1, Artisan::call('restaurants:import', ['file' => $this->source]));
        $this->assertFalse(str_contains(Artisan::output(), 'private fixture'));
        foreach (['restaurants', 'restaurant_translations', 'menu_categories', 'menu_items', 'tables'] as $table) {
            $this->assertDatabaseCount($table, 0);
        }
    }

    public function test_configured_qr_host_drives_the_actual_export_and_changing_it_changes_the_cards(): void
    {
        $server = $_SERVER;
        $env = $_ENV;
        try {
            $_SERVER['QR_HOST'] = $_ENV['QR_HOST'] = 'links.example';
            $_SERVER['QR_BASE_URL'] = $_ENV['QR_BASE_URL'] = '';
            config(['tables' => require config_path('tables.php')]);
        } finally {
            $_SERVER = $server;
            $_ENV = $env;
        }
        $id = $this->create();
        $this->artisan('tables:qr-pdf', ['restaurant' => (string) $id])->assertSuccessful();
        $files = glob(storage_path('app/restaurant-print/*.pdf'));
        $this->assertCount(1, $files);
        $bytes = file_get_contents($files[0]);
        $tables = DB::table('tables')->where('restaurant_id', $id)->orderBy('number')->get(['number', 'qr_token'])->all();
        $renderer = app(TableQrPdf::class);
        $this->assertTrue($bytes === $renderer->render($id, $tables, 'https://links.example'));
        $this->assertFalse($bytes === $renderer->render($id, $tables, 'https://other.example'));
    }

    public function test_private_pdf_is_paginated_scoped_and_reprint_does_not_mutate_tables(): void
    {
        $id = $this->create();
        $tokens = DB::table('tables')->orderBy('id')->pluck('qr_token')->all();
        $this->save(['slug' => 'other-venue', 'tables' => [77]] + $this->data);
        $this->create();
        foreach ([1, 2] as $count) {
            $this->assertSame(0, Artisan::call('tables:qr-pdf', ['restaurant' => (string) $id]));
            $files = glob(storage_path('app/restaurant-print/*.pdf'));
            $this->assertCount($count, $files);
            $pdf = file_get_contents($files[0]);
            $this->assertTrue(str_starts_with($pdf, '%PDF-1.4') && str_ends_with($pdf, "%%EOF\n"));
            $this->assertSame(7, substr_count($pdf, '/Subtype /Image'));
            $this->assertSame(2, substr_count($pdf, '/Type /Page '));
            $this->assertFalse(str_contains($pdf, 'Masa 77'));
            foreach ($tokens as $index => $token) {
                $this->assertTrue(str_contains($pdf, 'Masa '.($index + 1).')'));
                $this->assertFalse(str_contains(Artisan::output().$pdf, $token));
            }
        }
        $this->assertTrue($tokens === DB::table('tables')->where('restaurant_id', $id)->orderBy('id')->pluck('qr_token')->all());
    }

    public function test_unconfigured_noncanonical_or_unavailable_exports_write_nothing(): void
    {
        $id = $this->create();
        foreach ([null, 'http://test.example', 'https://test.example/', 'https://user@test.example', 'https://test.example:443', 'https://test.example?p', 'https://bad..example', 'https://test.example#frag'] as $url) {
            config(['tables.qr_base_url' => $url]);
            $this->artisan('tables:qr-pdf', ['restaurant' => (string) $id])->assertFailed();
        }
        config(['tables.qr_base_url' => 'https://test.example']);
        $this->artisan('tables:qr-pdf', ['restaurant' => '9223372036854775808'])->assertExitCode(2);
        $this->artisan('tables:qr-pdf', ['restaurant' => '999'])->assertFailed();
        DB::table('restaurants')->update(['status' => 'suspended']);
        $this->artisan('tables:qr-pdf', ['restaurant' => (string) $id])->assertFailed();
        $this->assertDirectoryDoesNotExist(storage_path('app/restaurant-print'));
    }
}
