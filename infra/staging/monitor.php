<?php

use App\Support\SentrySignal;

// Shared pure envelope builder only; no Laravel bootstrap or user context.
require '/app/app/Support/SentrySignal.php';
function request(string $url, array $options = []): string|false
{
    $ch = curl_init($url);
    curl_setopt_array($ch, $options + [CURLOPT_RETURNTRANSFER => true, CURLOPT_CONNECTTIMEOUT => 3,
        CURLOPT_TIMEOUT => 8, CURLOPT_FOLLOWLOCATION => false]);
    $body = curl_exec($ch);

    return curl_getinfo($ch, CURLINFO_RESPONSE_CODE) === 200 ? $body : false;
}

function healthy(string $host): bool
{
    // Compose networking handles the connection; TLS still validates the real host/IP.
    $body = request('https://'.$host.':8443/api/v1/health', [
        CURLOPT_CONNECT_TO => ["{$host}:8443:gateway:8443"],
    ]);

    return $body !== false && json_decode($body, true) === ['status' => 'ok'];
}

function reportSignal(string $dsn, string $kind): bool
{
    try {
        $event = SentrySignal::envelope($dsn, $kind, 'staging');

        return $event !== null && request($event['url'], [CURLOPT_POST => true, CURLOPT_POSTFIELDS => $event['body'],
            CURLOPT_HTTPHEADER => ['Content-Type: application/x-sentry-envelope', 'X-Sentry-Auth: '.$event['auth']],
        ]) !== false;
    } catch (Throwable) {
        return false;
    }
}

$host = getenv('STAGING_HOST');
if (! $host || ! filter_var($host, FILTER_VALIDATE_DOMAIN, FILTER_FLAG_HOSTNAME)) {
    exit(2);
}
if (($argv[1] ?? '') === '--once') {
    exit(healthy($host) ? 0 : 1);
}
$dsn = getenv('SENTRY_DSN') ?: '';
if ($dsn !== '' && ! SentrySignal::valid($dsn)) {
    fwrite(STDERR, "Invalid Sentry configuration.\n");
    exit(2);
}
$failures = $next = 0;
$retry = ['api' => 0, 'queue' => 0];
while (true) {
    // Coalesce each category. Never read files, paths, arbitrary text or exception data.
    foreach ($retry as $kind => $at) {
        $flag = SentrySignal::RELAY.'/'.$kind;
        clearstatcache(true, $flag);
        if ($dsn !== '' && $at <= time() && ! is_link($flag) && is_dir($flag)) {
            if (reportSignal($dsn, $kind)) {
                @rmdir($flag);
            }
            $retry[$kind] = time() + 300;
        }
    }
    if (healthy($host)) {
        if ($failures >= 3) {
            fwrite(STDOUT, "HTTPS health restored.\n");
        }
        $failures = $next = 0;
    } elseif (++$failures >= 3 && time() >= $next) {
        fwrite(STDERR, "HTTPS health unavailable.\n");
        $sent = $dsn !== '' && reportSignal($dsn, 'outage');
        $next = time() + ($sent ? 1800 : 300);
    }
    sleep(30);
}
