<?php

namespace Tests\Feature;

use Tests\TestCase;

final class TableLinkTest extends TestCase
{
    private const ORIGIN = 'https://table.example';

    protected function setUp(): void
    {
        parent::setUp();
        config(['app.name' => 'Fixture App', 'tables' => [
            'qr_host' => 'table.example', 'qr_base_url' => self::ORIGIN,
            'android_package_id' => 'example.fixture', 'android_signing_sha256' => str_repeat('ab:', 31).'cd',
            'ios_team_id' => 'A123456789', 'ios_bundle_id' => 'example.ios-client',
            'play_store_url' => 'https://play.google.com/store/apps/details?id=example.fixture',
            'app_store_url' => 'https://apps.apple.com/az/app/fixture/id123456789',
        ]]);
    }

    public function test_no_database_lookup_or_table_data_on_the_public_fallback(): void
    {
        foreach (['az' => 'Tətbiqi yüklə', 'en' => 'Download the app', 'ru' => 'Скачать приложение'] as $locale => $heading) {
            $page = $this->withHeader('Accept-Language', $locale)->get(self::ORIGIN.'/t/abC_-.~9')
                ->assertOk()->assertHeader('Referrer-Policy', 'no-referrer')->assertHeader('Content-Language', $locale)
                ->assertSeeText('Fixture App')->assertSeeText($heading)->assertDontSee('abC_-.~9')
                ->assertSee(config('tables.play_store_url'))->assertSee(config('tables.app_store_url'));
            $this->assertEmpty($page->headers->getCookies());
            $this->assertTrue($page->headers->hasCacheControlDirective('no-store'));
        }
    }

    public function test_absent_or_unapproved_store_urls_never_become_links(): void
    {
        $this->withHeader('Accept-Language', 'az');
        foreach ([
            ['', ''],
            ['https://play.google.com/store/apps/details?id=example.other', 'https://apps.apple.com.invalid/app/id1'],
            ['javascript:alert(1)', 'https://apps.apple.com/app/id1?extra=1'],
        ] as [$play, $apple]) {
            config(['tables.play_store_url' => $play, 'tables.app_store_url' => $apple]);
            $this->get(self::ORIGIN.'/t/table123')->assertOk()->assertDontSee('href=', false)->assertSeeText('Mağaza keçidləri');
        }
    }

    public function test_path_and_origin_are_canonical_and_legacy_conflicts_fail_closed(): void
    {
        foreach (['tiny', 'table123?next=example', 'ta%62le123', str_repeat('x', 256)] as $value) {
            $this->get(self::ORIGIN.'/t/'.$value)->assertNotFound();
        }
        foreach (['/t/table123', '/.well-known/assetlinks.json', '/.well-known/apple-app-site-association'] as $path) {
            $this->get('https://other.example'.$path)->assertNotFound();
            config(['tables.qr_base_url' => null]);
            $this->get(self::ORIGIN.$path)->assertNotFound();
            config(['tables.qr_base_url' => self::ORIGIN]);
        }
    }

    public function test_public_associations_are_json_without_redirects_and_hide_missing_or_invalid_config(): void
    {
        $android = self::ORIGIN.'/.well-known/assetlinks.json';
        $apple = self::ORIGIN.'/.well-known/apple-app-site-association';
        $this->get($android)->assertOk()->assertHeader('Content-Type', 'application/json')->assertExactJson([[
            'relation' => ['delegate_permission/common.handle_all_urls'],
            'target' => ['namespace' => 'android_app', 'package_name' => 'example.fixture', 'sha256_cert_fingerprints' => [str_repeat('AB:', 31).'CD']],
        ]]);
        $this->get($apple)->assertOk()->assertHeader('Content-Type', 'application/json')->assertExactJson([
            'applinks' => ['apps' => [], 'details' => [['appID' => 'A123456789.example.ios-client', 'paths' => ['/t/*']]]],
        ]);
        foreach (['android_signing_sha256' => $android, 'android_package_id' => $android, 'ios_team_id' => $apple, 'ios_bundle_id' => $apple] as $field => $url) {
            $key = 'tables.'.$field;
            $old = config($key);
            foreach ([null, '', 'bad/id'] as $value) {
                config([$key => $value]);
                $this->get($url)->assertNotFound()->assertContent('');
            }
            config([$key => $old]);
        }
    }
}
