"""Run the actual rollout against a new local Compose project, not the server checkout."""
import base64
import json
import os
from pathlib import Path
import re
import secrets
import shutil
import subprocess
import sys
import tempfile


ROOT = Path(__file__).resolve().parents[2]
PROJECT = 'restodrill' + secrets.token_hex(10)
IMAGE = 'resto-drill:' + PROJECT
ENV = {k: v for k, v in os.environ.items() if not k.upper().startswith(
    ('DOCKER_', 'COMPOSE_', 'RESTO_', 'BASH_ENV', 'BASH_FUNC_', 'ENV', 'CDPATH'))}
ENV.update(MSYS_NO_PATHCONV='1', MSYS2_ARG_CONV_EXCL='*')
RESULT = {'project': PROJECT, 'passed': False}


def require(condition):
    if not condition:
        raise RuntimeError('check failed')


def run(*args, timeout=180, check=True, data=None):
    # Resolve via PATH first: on Windows a bare bash can start the system WSL bridge.
    program = shutil.which(args[0])
    require(program)
    result = subprocess.run([program, *args[1:]], cwd=ROOT, env=ENV, input=data, capture_output=True, timeout=timeout)
    if check and result.returncode:
        data = (result.stdout + result.stderr).lower()
        RESULT['diagnosis'] = [hint for hint in (
            'permission denied', 'not found', 'invalid mount', 'no such file', 'unhealthy',
            'not running', 'cannot create', 'pull access denied', 'checksum mismatch',
            'restoration failed', 'restore failed', 'invalid rdb', 'not supported', 'timed out',
            'failed to solve', 'invalid reference', 'not a valid archive', 'database is uninitialized',
        ) if hint.encode() in data]
        raise RuntimeError('operation failed')
    return result


def vacant():
    for cmd in [('volume', 'ls'), ('network', 'ls'), ('ps', '-a')]:
        fmt = '{{.Names}}' if cmd[0] == 'ps' else '{{.Name}}'
        if PROJECT.encode() in run('docker', *cmd, '--format', fmt).stdout:
            return False
    return True


def retention_checks(work, path):
    # All copies here contain only the temporary probe. A real off-site restore
    # must be verified separately by an operator, never by the backup writer.
    root = work / 'expiry'
    root.mkdir()
    old = root / '20000101T010000Z-abcdefgh'
    fresh = root / '20000101T010001Z-abcdefgh'
    unverified = root / '20000101T010002Z-abcdefgh'
    stale = root / '20000101T010003Z-abcdefgh'
    for folder in (old, fresh, unverified, stale):
        shutil.copytree(path, folder)
        if folder != fresh:
            os.utime(folder / 'COMPLETE', (946684800, 946684800))
        if folder != unverified:
            shutil.copyfile(folder / 'SHA256SUMS', folder / 'OFFSITE_VERIFIED')
    (stale / 'redis.rdb').write_bytes(b'invalid')
    command = (sys.executable, 'infra/staging/retention.py', root)
    run(*command)
    require(old.exists())
    run(*command, '--expire-verified')
    require(set(root.iterdir()) == {fresh, unverified, stale})
    RESULT['retentionGuards'] = 5


def exercise(work):
    RESULT['step'] = 'local Docker'
    require(len(sys.argv) == 1 and not os.getenv('DOCKER_HOST') and not os.getenv('DOCKER_CONTEXT'))
    endpoint = run('docker', 'context', 'inspect', '--format', '{{.Endpoints.docker.Host}}').stdout
    require(endpoint.startswith((b'npipe://', b'unix:///')) and vacant())
    require(not run('docker', 'image', 'ls', '-q', IMAGE).stdout.strip())
    RESULT['step'] = 'temporary identity'
    tls = work / 'tls'
    tls.mkdir()
    run('openssl', 'req', '-x509', '-newkey', 'rsa:2048', '-nodes', '-days', '1',
        '-subj', '/CN=drill.test', '-addext', 'subjectAltName=DNS:drill.test',
        '-keyout', tls / 'privkey.pem', '-out', tls / 'fullchain.pem')
    (work / 'local.ini').write_text('curl.cainfo=/tmp/ca.pem\nopenssl.cafile=/tmp/ca.pem\n')
    env = work / 'empty.env'
    env.touch()
    ENV.update({key: secrets.token_hex(32) for key in (
        'POSTGRES_PASSWORD', 'DB_PASSWORD', 'REDIS_PASSWORD', 'REVERB_APP_SECRET', 'PAYMENT_WEBHOOK_SECRET')})
    ENV.update(RESTO_IMAGE=IMAGE, STAGING_HOST='drill.test', RESTO_HOST_MODE='domain', TLS_DIR=tls.as_posix(),
               REVERB_APP_KEY=secrets.token_hex(12), APP_KEY='base64:' + base64.b64encode(secrets.token_bytes(32)).decode(),
               SENTRY_DSN='', QR_HOST='drill.test', QR_BASE_URL='', PLAY_STORE_URL='', APP_STORE_URL='',
               ANDROID_PACKAGE_ID='', ANDROID_SIGNING_SHA256='', IOS_TEAM_ID='', IOS_BUNDLE_ID='')
    override = work / 'local.yml'
    override.write_text(f'''services:
  api-a:
    networks: !override [private]
  api-b:
    networks: !override [private]
  gateway:
    ports: !reset []
    networks: !override [private]
  monitor:
    networks: !override [private]
    volumes:
      - "{tls.as_posix()}/fullchain.pem:/tmp/ca.pem:ro"
      - "{work.as_posix()}/local.ini:/usr/local/etc/php/conf.d/local.ini:ro"
''')
    compose = ('docker', 'compose', '--env-file', env.as_posix(), '-p', PROJECT,
               '-f', 'infra/docker-compose.prod.yml', '-f', override.as_posix())
    RESULT['step'] = 'isolation'
    cfg = json.loads(run(*compose, 'config', '--format', 'json').stdout)
    require(cfg['name'] == PROJECT and cfg['networks']['private']['internal'])
    require(set(cfg['services']) == {'gateway', 'api-a', 'api-b', 'db', 'redis', 'worker', 'reverb', 'monitor'})
    require(set(cfg['volumes']) == {'pgdata', 'redisdata', 'signals'})
    for item in ('volumes', 'networks'):
        for key, spec in cfg[item].items():
            require(not spec.get('external') and spec['name'] == PROJECT + '_' + key)
    for svc in cfg['services'].values():
        require(not svc.get('ports') and set(svc['networks']) == {'private'})
        require(not svc.get('network_mode') and not svc.get('privileged'))
        for mount in svc.get('volumes', []):
            require(mount.get('read_only') or mount['source'] in ('pgdata', 'redisdata', 'signals'))
    driver = work / 'driver.sh'
    driver.write_text('''set -euo pipefail
umask 077
action=$1; snapshots=$2; shift 2
args=("$@")
dc() { "${args[@]}" "$@"; }
source infra/staging/backup.sh
source infra/staging/rollout.sh
"$action" "$snapshots"
''', newline='\n')
    try:
        RESULT['step'] = 'rollout'
        run('bash', driver.as_posix(), 'rollout', (work / 'before').as_posix(), *compose, timeout=900)
        require(len(list((work / 'before').glob('*/COMPLETE'))) == 1)
        RESULT['step'] = 'HTTPS and services'
        require(len(run(*compose, 'ps', '-q', '--status', 'running').stdout.splitlines()) == 8)
        run(*compose, 'exec', '-T', 'monitor', 'php', '/opt/resto/monitor.php', '--once')
        query = (*compose, 'exec', '-T', 'db', 'psql', '-X', '-U', 'resto_owner', '-d', 'resto_stage',
                 '-Atq', '-v', 'ON_ERROR_STOP=1', '-c')
        count = int(run(*query, 'SELECT count(*) FROM migrations').stdout)
        require(count == len(list((ROOT / 'backend/database/migrations').glob('*.php'))))
        run(*query, 'CREATE TABLE drill_probe (amount_minor bigint); INSERT INTO drill_probe VALUES (3000), (500);')
        RESULT.update(https=True, migrations=count, services=8)
        RESULT['step'] = 'operator import and private PDF'
        api = (*compose, 'exec', '-T', 'api-a')
        fixture = json.loads((ROOT / 'backend/resources/examples/restaurant.json').read_bytes())
        # Only a synthetic, local-only contact. No SMS driver, external route or persistent import.
        fixture['phone'] = '+9941' + '0' * 8
        run(*api, 'sh', '-ec', 'umask 077; cat >/tmp/venue.json', data=json.dumps(fixture).encode())
        create = (*api, 'php', 'artisan', 'restaurants:import', '/tmp/venue.json')
        run(*create, '--check')
        require(run(*query, 'SELECT count(*) FROM restaurants').stdout.strip() == b'0')
        run(*create)
        venue = int(run(*query, 'SELECT id FROM restaurants').stdout)
        run(*api, 'php', 'artisan', 'tables:qr-pdf', str(venue))
        run(*api, 'sh', '-ec', 'set -- storage/app/restaurant-print/*.pdf; test "$#" = 1; '
            'test -s "$1" && test "$(stat -c %a "$1")" = 600')
        tables = len(fixture['tables'])
        RESULT.update(venueImported=True, pdfPrivate=True, tables=tables)
        RESULT['step'] = 'private monitor relay'
        # DSN is intentionally empty in the isolated monitor. Verify only that
        # the non-root producer and consumer can signal through the private volume.
        run(*api, 'sh', '-ec', 'mkdir /opt/resto/signals/api')
        run(*compose, 'exec', '-T', 'monitor', 'sh', '-ec', 'test -z "$SENTRY_DSN"; rmdir /opt/resto/signals/api')
        RESULT['relay'] = True
        RESULT['step'] = 'reactivate cached image'
        before = run(*compose, 'ps', '-q', 'worker', 'reverb').stdout.splitlines()
        run('bash', driver.as_posix(), 'activate', (work / 'before').as_posix(), *compose, timeout=420)
        after = run(*compose, 'ps', '-q', 'worker', 'reverb').stdout.splitlines()
        require(len(before) == len(after) == 2 and set(before).isdisjoint(after))
        RESULT['restarted'] = True
        RESULT['step'] = 'backup'
        run('bash', driver.as_posix(), 'backup', (work / 'daily').as_posix(), *compose)
        complete, = (work / 'daily').glob('*/COMPLETE')
        path = complete.parent
        restore = ('bash', 'infra/staging/restore.sh', path.as_posix())
        RESULT['step'] = 'recovery'
        restored = run(*restore, '--retain').stdout
        owned = re.search(rb'volume\): ([a-f0-9]{64})', restored)[1].decode()
        try:
            require(f'migrations={count};'.encode() in restored)
            total = run('docker', 'exec', owned, 'psql', '-X', '-U', 'resto_owner', '-d', 'resto_recovery',
                        '-Atc', 'SELECT count(*), sum(amount_minor) FROM drill_probe').stdout
            require(total.strip() == b'2|3500')
            recovered = run('docker', 'exec', owned, 'psql', '-X', '-U', 'resto_owner', '-d',
                            'resto_recovery', '-Atc', 'SELECT count(*) FROM tables').stdout
            require(int(recovered) == tables)
        finally:
            run('docker', 'rm', '-fv', owned)
        RESULT.update(restored=True, probeRows=2, probeMinor=3500)
        RESULT['step'] = 'retention'
        retention_checks(work, path)
        RESULT['step'] = 'tamper rejection'
        with (path / 'database.dump').open('ab') as archive:
            archive.write(b'corrupted')
        rejection = run(*restore, check=False)
        require(rejection.returncode and b'Snapshot checksum mismatch.' in rejection.stderr)
        RESULT['tamperRejected'] = True
    finally:
        run(*compose, 'down', '--volumes', '--timeout', '15')
        if run('docker', 'image', 'ls', '-q', IMAGE).stdout.strip():
            run('docker', 'image', 'rm', IMAGE)
        require(vacant())
        RESULT['cleaned'] = True


if __name__ == '__main__':
    try:
        with tempfile.TemporaryDirectory(prefix='resto-drill-') as folder:
            exercise(Path(folder))
        RESULT.update(step='complete', passed=True)
    except Exception as error:
        RESULT['error'] = type(error).__name__
    print(json.dumps(RESULT))
    sys.exit(0 if RESULT['passed'] else 1)
