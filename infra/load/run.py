"""Bounded local T23 acceptance. No URL, account or database arguments."""
import base64
import json
import os
from pathlib import Path
import secrets
import subprocess
import sys
import tempfile


ROOT = Path(__file__).resolve().parents[2]
PROJECT = 'restoload' + secrets.token_hex(8)
LABEL = 'label=com.docker.compose.project=' + PROJECT
SAFE = {k: v for k, v in os.environ.items() if not k.upper().startswith(('COMPOSE_', 'DOCKER_', 'RESTO_', 'K6_'))}
RESULT = {'project': PROJECT, 'passed': False}


def require(condition):
    if not condition:
        raise RuntimeError('check failed')


def run(*args, data=None, timeout=180):
    proc = subprocess.run(args, cwd=ROOT, env=SAFE, input=data, capture_output=True, timeout=timeout)
    # Never echo container streams or the fixture pipe.
    if proc.returncode:
        RESULT['exit'] = proc.returncode
        RESULT['diagnostics'] = [hint for hint in (
            'permission denied', 'not found', 'invalid mount', 'no such file', 'is a directory',
            'empty', 'no such host', 'read-only', 'unexpected end', 'unknown flag', 'invalid argument',
            'address already in use', 'failed to mount', 'not allowed', 'not a directory', 'executable file',
            'certificate', 'cannot create', 'thresholds', 'timed out', 'not supported', 'syntaxerror',
        ) if hint.encode() in proc.stderr.lower()]
        raise RuntimeError('operation failed')
    return proc.stdout.strip()


def free():
    return not any(run('docker', *cmd, '--filter', LABEL, '-q') for cmd in
                   [('ps', '-a'), ('volume', 'ls'), ('network', 'ls')])


def exercise(work):
    RESULT['step'] = 'local Docker'
    require(len(sys.argv) == 1 and not os.getenv('DOCKER_HOST') and not os.getenv('DOCKER_CONTEXT'))
    endpoint = run('docker', 'context', 'inspect', '--format', '{{.Endpoints.docker.Host}}')
    require(endpoint.startswith((b'npipe://', b'unix:///')) and free())
    for cmd in [('volume', 'ls'), ('network', 'ls'), ('ps', '-a')]:
        fmt = '{{.Names}}' if cmd[0] == 'ps' else '{{.Name}}'
        require(PROJECT.encode() not in run('docker', *cmd, '--format', fmt))

    RESULT['step'] = 'temporary identity'
    env = work / 'empty.env'
    env.touch()
    image = 'resto-load:' + PROJECT
    SAFE.update({key: secrets.token_hex(32) for key in (
        'POSTGRES_PASSWORD', 'DB_PASSWORD', 'REDIS_PASSWORD', 'REVERB_APP_SECRET', 'PAYMENT_WEBHOOK_SECRET')})
    SAFE.update(RESTO_IMAGE=image, STAGING_HOST='load.test', LOAD_DATABASE=PROJECT, TLS_DIR=work.as_posix(),
                REVERB_APP_KEY=secrets.token_hex(12), APP_KEY='base64:' + base64.b64encode(secrets.token_bytes(32)).decode(),
                SENTRY_DSN='', QR_BASE_URL='')
    run('openssl', 'req', '-x509', '-newkey', 'rsa:2048', '-nodes', '-days', '1', '-subj', '/CN=load.test',
        '-addext', 'subjectAltName=DNS:load.test', '-keyout', work / 'privkey.pem', '-out', work / 'fullchain.pem')

    def dc(*args, **kwargs):
        return run('docker', 'compose', '--env-file', env, '-p', PROJECT, '-f', 'infra/docker-compose.prod.yml',
                   '-f', 'infra/load/isolate.yml', *args, **kwargs)

    def query(sql):
        return dc('exec', '-T', 'db', 'psql', '-X', '-U', 'resto_owner', '-d', PROJECT, '-Atc', sql).decode()

    RESULT['step'] = 'isolation'
    config = json.loads(dc('config', '--format', 'json'))
    services = config['services']
    require(config['name'] == PROJECT and config['networks']['private']['internal'])
    require(config['networks']['private']['name'] == PROJECT + '_private')
    require(not config['networks']['private'].get('external'))
    require('load.test' in services['gateway']['networks']['private']['aliases'])
    require(set(config['volumes']) == {'pgdata', 'redisdata', 'signals'})
    for key, vol in config['volumes'].items():
        require(vol['name'] == PROJECT + '_' + key and not vol.get('external'))
    for name in ['db', 'redis', 'gateway', 'api-a', 'api-b', 'reverb', 'k6']:
        svc = services[name]
        require(not svc.get('ports') and set(svc['networks']) == {'private'})
        require(not svc.get('network_mode') and not svc.get('privileged'))
        for mount in svc.get('volumes', []):
            require(mount.get('read_only') or mount['source'] in ('pgdata', 'redisdata', 'signals'))
    require(services['db']['environment']['POSTGRES_DB'] == PROJECT)
    require(all(services[s]['environment']['DB_DATABASE'] == PROJECT for s in ('api-a', 'api-b', 'reverb')))
    require(services['k6']['logging']['driver'] == services['api-a']['logging']['driver'] == 'none')
    RESULT['step'] = 'build'
    dc('build', 'api-a', timeout=600)
    try:
        up = ('up', '-d', '--wait', '--wait-timeout', '120', '--pull', 'never', '--no-build')
        once = ('run', '--no-deps', '-T', '--rm', '--pull', 'never')
        RESULT['step'] = 'fresh services'
        dc(*up, 'db', 'redis')
        RESULT['step'] = 'migrations'
        dc(*once, 'api-a', 'php', 'artisan', 'migrate', '--force', '--no-interaction')
        RESULT['step'] = 'indexes'
        indexes = query("SELECT indexdef FROM pg_indexes WHERE schemaname='public'").lower()
        for definition in ('restaurants using gist (location)', 'orders using btree (restaurant_id, status, id)',
                           'payments using btree (order_id, idempotency_key)'):
            require(any(definition in row and (not definition.startswith('payments') or 'unique index' in row)
                        for row in indexes.splitlines()))
        RESULT['indexes'] = 3
        RESULT['step'] = 'isolated seed'
        seeders = (ROOT / 'backend/database/seeders').as_posix()
        script = (ROOT / 'infra/load/seed.php').as_posix()
        fixture = dc(*once, '-e', 'APP_ENV=local', '-v', seeders + ':/fixtures:ro', '-v', script + ':/seed.php:ro',
                     'api-a', 'php', '/seed.php')
        clients = json.loads(fixture)['clients']
        require(len(clients) == len(set(clients)) == 200)
        del clients
        RESULT['step'] = 'HTTPS gateway'
        dc(*up, 'api-a', 'api-b', 'reverb', 'gateway')
        dc('exec', '-T', 'gateway', 'nginx', '-t')
        RESULT['step'] = 'k6'
        metrics = json.loads(dc(*once, 'k6', data=fixture, timeout=300))
        del fixture
        RESULT['metrics'] = metrics
        RESULT['step'] = 'reconciliation'
        counts = query('''SELECT count(*), count(distinct user_id), count(distinct restaurant_id),
            count(distinct table_id), count(*) filter(where status='created' and coupon_minor=0)
            FROM orders''')
        RESULT['counts'] = counts
        require(counts == '600|200|5|30|600')
        require(query('SELECT count(*) FROM (SELECT user_id FROM orders GROUP BY user_id HAVING count(*)=3) x') == '200')
        require(query('''SELECT count(distinct o.id) FROM orders o JOIN order_items i ON i.order_id=o.id
            WHERE i.quantity=2 AND o.total_minor=i.unit_price_minor*2
            AND o.total_minor=o.subtotal_minor-o.discount_minor''') == '600')
        require(query('SELECT count(*) FROM payments') == '0')
        require(metrics['vus']['max'] == 200)
        require(metrics['iterations']['count'] == 600 and metrics['http_reqs']['count'] == 1800)
        require(metrics['http_req_failed']['rate'] < .01 and metrics['journey_failed']['rate'] < .01)
        RESULT['step'] = 'verified'
    finally:
        # Only the randomized, pre-checked project; never the dev or staging stack.
        dc('down', '--volumes', '--timeout', '12')
        require(free())
        run('docker', 'image', 'rm', image)
        RESULT['removed'] = True


if __name__ == '__main__':
    try:
        with tempfile.TemporaryDirectory(prefix=PROJECT) as directory:
            exercise(Path(directory))
        RESULT['passed'] = True
    except Exception as exc:
        RESULT['failure'] = type(exc).__name__
    print(json.dumps(RESULT))
    sys.exit(0 if RESULT['passed'] else 1)
