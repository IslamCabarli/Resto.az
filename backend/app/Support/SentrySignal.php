<?php

namespace App\Support;

use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Throwable;

/** An allowlist, not a string scrubber. Never accept exception, request, job or user data. */
final class SentrySignal
{
    public const RELAY = '/opt/resto/signals';

    private const MESSAGES = [
        'api' => 'Resto API error',
        'queue' => 'Resto background job failed',
        'outage' => 'Resto: three consecutive HTTPS health checks failed',
    ];

    public static function valid(string $dsn): bool
    {
        return preg_match('~\Ahttps://[a-zA-Z0-9]{1,128}@([a-zA-Z0-9.-]{1,253})/[1-9][0-9]{0,19}\z~', $dsn, $matches)
            && filter_var($matches[1], FILTER_VALIDATE_DOMAIN, FILTER_FLAG_HOSTNAME);
    }

    /** @return array{url:string, auth:string, body:string}|null */
    public static function envelope(string $dsn, string $kind, string $environment): ?array
    {
        if (! isset(self::MESSAGES[$kind]) || ! self::valid($dsn) || ! in_array($environment, ['production', 'staging', 'local', 'testing'], true)) {
            return null;
        }
        $target = parse_url($dsn);
        $id = bin2hex(random_bytes(16));
        $event = ['event_id' => $id, 'timestamp' => gmdate('c'), 'level' => 'error',
            'environment' => $environment, 'platform' => 'php', 'message' => self::MESSAGES[$kind]];

        return [
            'url' => 'https://'.$target['host'].'/api'.$target['path'].'/envelope/',
            'auth' => 'Sentry sentry_version=7, sentry_key='.$target['user'],
            'body' => json_encode(['event_id' => $id])."\n".'{"type":"event"}'."\n".json_encode($event)."\n",
        ];
    }

    public static function capture(string $kind): void
    {
        try {
            $dsn = (string) config('services.sentry.dsn');
            if (! in_array($kind, ['api', 'queue'], true) || ! self::valid($dsn)) {
                return;
            }
            if (config('services.sentry.relay') === true && app()->environment('staging')) {
                // No Internet route on the application network. Signal by presence only.
                @mkdir(self::RELAY.'/'.$kind, 0700);

                return;
            }
            $event = self::envelope($dsn, $kind, app()->environment());
            if ($event && Cache::add('resto:incident:'.$kind, true, 60)) {
                Http::withoutRedirecting()->connectTimeout(1)->timeout(2)
                    ->withHeaders(['X-Sentry-Auth' => $event['auth']])
                    ->withBody($event['body'], 'application/x-sentry-envelope')->post($event['url']);
            }
        } catch (Throwable) {
            // No recursive error reporting, retries, DSN or transport diagnostics.
        }
    }
}
