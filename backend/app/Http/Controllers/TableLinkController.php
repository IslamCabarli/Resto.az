<?php

namespace App\Http\Controllers;

use App\Support\ApiLocale;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

final class TableLinkController
{
    // Public landing page only. Never resolve a private table here, echo the
    // token into HTML, or forward it to a store (including via Referer).
    public function fallback(Request $request): Response
    {
        if (! $this->configuredHost($request) || ! preg_match('~\A/t/[a-zA-Z0-9._\~-]{8,255}\z~', $request->getRequestUri())) {
            return $this->missing();
        }

        $locale = ApiLocale::resolve($request);
        $play = (string) config('tables.play_store_url');
        $apple = (string) config('tables.app_store_url');
        $package = (string) config('tables.android_package_id');
        $stores = [];
        if ($this->validPackage($package) && $play === 'https://play.google.com/store/apps/details?id='.$package) {
            $stores['Google Play'] = $play;
        }
        if (preg_match('~\Ahttps://apps\.apple\.com/(?:[a-z]{2}/)?app/(?:[a-zA-Z0-9._%-]+/)?id[0-9]{1,20}\z~', $apple)) {
            $stores['App Store'] = $apple;
        }

        return response()->view('table-link', compact('locale', 'stores'))->withHeaders([
            'Cache-Control' => 'no-store',
            'Referrer-Policy' => 'no-referrer',
            'X-Robots-Tag' => 'noindex, nofollow',
            'Content-Language' => $locale,
            'Vary' => 'Accept-Language',
            'Content-Security-Policy' => "default-src 'none'; style-src 'unsafe-inline'; frame-ancestors 'none'; base-uri 'none'",
        ]);
    }

    public function android(Request $request): Response
    {
        $package = (string) config('tables.android_package_id');
        $fingerprint = strtoupper((string) config('tables.android_signing_sha256'));
        if (! $this->configuredHost($request) || ! $this->validPackage($package)
            || ! preg_match('/\A(?:[0-9A-F]{2}:){31}[0-9A-F]{2}\z/', $fingerprint)) {
            return $this->missing();
        }

        return response()->json([[
            'relation' => ['delegate_permission/common.handle_all_urls'],
            'target' => [
                'namespace' => 'android_app', 'package_name' => $package,
                'sha256_cert_fingerprints' => [$fingerprint],
            ],
        ]]);
    }

    public function apple(Request $request): Response
    {
        $team = (string) config('tables.ios_team_id');
        $bundle = (string) config('tables.ios_bundle_id');
        if (! $this->configuredHost($request) || ! preg_match('/\A[A-Z0-9]{10}\z/', $team)
            || ! preg_match('/\A[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)+\z/', $bundle)) {
            return $this->missing();
        }

        return response()->json(['applinks' => [
            'apps' => [],
            'details' => [['appID' => $team.'.'.$bundle, 'paths' => ['/t/*']]],
        ]]);
    }

    private function configuredHost(Request $request): bool
    {
        $host = (string) config('tables.qr_host');

        return $host !== '' && filter_var($host, FILTER_VALIDATE_DOMAIN, FILTER_FLAG_HOSTNAME)
            && ! str_ends_with($host, '.') && strtolower($host) === $request->getHost()
            && config('tables.qr_base_url') === 'https://'.$host;
    }

    private function validPackage(string $package): bool
    {
        return (bool) preg_match('/\A[A-Za-z][A-Za-z0-9_]*(?:\.[A-Za-z][A-Za-z0-9_]*)+\z/', $package);
    }

    private function missing(): Response
    {
        return response('', 404, ['Cache-Control' => 'no-store', 'Referrer-Policy' => 'no-referrer']);
    }
}
