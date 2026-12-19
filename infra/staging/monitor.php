<?php

// Deliberately no Laravel bootstrap, request context or exception payloads.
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

function reportOutage(array $destination): bool
{
    [, $key, $host, $project] = $destination;
    $event = ['event_id' => bin2hex(random_bytes(16)), 'timestamp' => gmdate('c'),
        'level' => 'error', 'environment' => 'staging', 'platform' => 'php',
        'message' => 'Resto staging: three consecutive HTTPS health checks failed'];
    $payload = json_encode(['event_id' => $event['event_id']])."\n".'{"type":"event"}'."\n".json_encode($event)."\n";

    return request('https://'.$host.'/api/'.$project.'/envelope/', [CURLOPT_POST => true, CURLOPT_POSTFIELDS => $payload,
        CURLOPT_HTTPHEADER => ['Content-Type: application/x-sentry-envelope', 'X-Sentry-Auth: Sentry sentry_version=7, sentry_key='.$key],
    ]) !== false;
}

$host = getenv('STAGING_HOST');
if (! $host || ! filter_var($host, FILTER_VALIDATE_DOMAIN, FILTER_FLAG_HOSTNAME)) {
    exit(2);
}
if (($argv[1] ?? '') === '--once') {
    exit(healthy($host) ? 0 : 1);
}
$dsn = getenv('SENTRY_DSN') ?: '';
if ($dsn !== '' && ! preg_match('~\Ahttps://([a-zA-Z0-9]+)@([a-zA-Z0-9.-]+)/([0-9]+)\z~', $dsn, $destination)) {
    fwrite(STDERR, "Invalid Sentry configuration.\n");
    exit(2);
}
$failures = $next = 0;
while (true) {
    if (healthy($host)) {
        if ($failures >= 3) {
            fwrite(STDOUT, "HTTPS health restored.\n");
        }
        $failures = $next = 0;
    } elseif (++$failures >= 3 && time() >= $next) {
        fwrite(STDERR, "HTTPS health unavailable.\n");
        $sent = $dsn !== '' && reportOutage($destination);
        $next = time() + ($sent ? 1800 : 300);
    }
    sleep(30);
}
