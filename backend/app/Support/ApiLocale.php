<?php

namespace App\Support;

use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

final class ApiLocale
{
    public const DEFAULT = 'az';

    public static function isApi(Request $request): bool
    {
        return $request->is('api', 'api/*', 'broadcasting/auth');
    }

    public static function resolve(Request $request): string
    {
        $locale = self::DEFAULT;
        $quality = 0.0;

        foreach (explode(',', $request->header('Accept-Language', '')) as $range) {
            // Accept only supported language ranges and valid HTTP quality values.
            if (! preg_match('/^\s*(az|en|ru)(?:-[a-z0-9]{1,8})*\s*(?:;\s*q=(0(?:\.[0-9]{0,3})?|1(?:\.0{0,3})?))?\s*$/iD', $range, $matches)) {
                continue;
            }

            $candidateQuality = isset($matches[2]) ? (float) $matches[2] : 1.0;

            if ($candidateQuality > $quality) {
                $locale = strtolower($matches[1]);
                $quality = $candidateQuality;
            }
        }

        return $locale;
    }

    public static function withHeaders(Response $response, Request $request): Response
    {
        $response->headers->set('Content-Language', self::resolve($request));
        $vary = array_map('strtolower', $response->getVary());

        if (! in_array('*', $vary, true) && ! in_array('accept-language', $vary, true)) {
            $response->setVary('Accept-Language', false);
        }

        return $response;
    }
}
