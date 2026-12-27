"""Opt-in, local-only complement to infra/load/run.py (Python 3.10+).

Run `python3 -IB infra/load/measure.py --run` from a trusted local checkout.
No env file, endpoint, project, command or workload overrides are accepted.
Output: newline-delimited JSON. Never emit a subprocess stream or exception text.
"""
import hashlib
import importlib.util
import json
import math
import os
import re
import shutil
import signal
import statistics
import subprocess
import sys
import tempfile
import threading
import time
from pathlib import Path

# Only diagnostic types and fixed labels may reach the report.
FAILURES = (OSError, ValueError, TypeError, LookupError, AttributeError, ArithmeticError,
            RuntimeError, subprocess.SubprocessError, ImportError, EOFError)
INTERRUPTIBLE = (*FAILURES, KeyboardInterrupt)
HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
SERVICES = ('db', 'redis', 'gateway', 'api-a', 'api-b', 'worker', 'monitor', 'reverb')
APPS = ('api-a', 'api-b', 'worker', 'reverb')
LOCAL_LOGS = ('none', 'local', 'json-file', 'journald')
METRICS = ('iterations', 'vus', 'http_reqs', 'http_req_failed', 'journey_failed',
           'http_req_duration', 'list_ms', 'menu_ms', 'create_ms', 'journey_ms')
P14_FILES = ('-f', 'infra/docker-compose.prod.yml', '-f', 'infra/load/isolate.yml')
# Keep everything on the P14 private network. As in rehearse.py, trust only
# the generated certificate; worker needs it for internal HTTPS publishing too.
OVERLAY = '''services:
  worker:
    environment:
      DB_DATABASE: ${LOAD_DATABASE:?}
    volumes: &trust
      - ${TLS_DIR}/fullchain.pem:/tmp/ca.pem:ro
      - ${TLS_DIR}/trust.ini:/usr/local/etc/php/conf.d/local.ini:ro
  monitor:
    networks: !override [private]
    volumes: *trust
'''
# backup.sh hard-codes staging's database. Bind exactly that dump's -d argument
# to the random P14 database, never execute a command against resto_stage.
BACKUP = r'''set -euo pipefail
umask 077
dest=$1; project=$2; shift 2
compose=("$@")
[[ $project =~ ^restoload[0-9a-f]{16}$ ]]
dc() {
    if [[ $1 == exec && $2 == -T && $3 == db && $4 == pg_dump ]]; then
        [[ $# == 9 && $5 == -U && $6 == resto_owner && $7 == -d && $8 == resto_stage && $9 == -Fc ]] || return 2
        "${compose[@]}" exec -T db pg_dump -U resto_owner -d "$project" -Fc
    else
        "${compose[@]}" "$@"
    fi
}
source infra/staging/backup.sh
backup "$dest"
'''
# Separate from the k6 journey. No subscription, tokens or customer identities.
# The client runs in monitor, not Reverb. Keep stdin open as a bounded barrier
# while the parent samples; fail if a peer closes or sends unexpected traffic.
WS = r'''
$key = trim(fgets(STDIN)); $peers = [];
if (!preg_match('/^[a-f0-9]{24}$/D', $key)) exit(2);
function take($s, $n) {
    $out = '';
    while (strlen($out) < $n) {
        $b = fread($s, $n - strlen($out)); if ($b === false || $b === '') exit(3); $out .= $b;
    }
    return $out;
}
for ($i = 0; $i < (int)$argv[1]; ++$i) {
    $s = stream_socket_client('tls://load.test:8443', $errno, $errstr, 3);
    if (!$s) exit(4);
    stream_set_timeout($s, 4);
    $nonce = base64_encode(random_bytes(16));
    fwrite($s, "GET /app/$key?protocol=7&client=js&version=8.4.0 HTTP/1.1\r\nHost: load.test\r\nOrigin: https://load.test\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Key: $nonce\r\nSec-WebSocket-Version: 13\r\n\r\n");
    if (!str_starts_with(fgets($s), 'HTTP/1.1 101 ')) exit(5);
    $accept = base64_encode(sha1($nonce.'258EAFA5-E914-47DA-95CA-C5AB0DC85B11', true));
    $ok = false;
    while (($h = fgets($s)) !== false && trim($h) !== '') {
        if (strcasecmp(trim($h), 'Sec-WebSocket-Accept: '.$accept) === 0) $ok = true;
    }
    if (!$ok || ord(take($s, 1)) !== 129) exit(6);
    $n = ord(take($s, 1)); if ($n === 126) $n = unpack('n', take($s, 2))[1];
    if ($n > 4096 || (json_decode(take($s, $n), true)['event'] ?? '') !== 'pusher:connection_established') exit(7);
    $peers[] = $s;
}
echo "ready\n"; fflush(STDOUT);
if (trim(fgets(STDIN)) !== 'finish') exit(8);
$w = $e = null;
if (stream_select($peers, $w, $e, 0) !== 0) exit(9);
echo "ok\n";
'''


def require(ok):
    if not ok:
        raise RuntimeError('invariant')


def load_p14():
    sys.dont_write_bytecode = True
    spec = importlib.util.spec_from_file_location('p14_local', ROOT / 'infra/load/run.py')
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    require(module.ROOT == ROOT and re.fullmatch('restoload[0-9a-f]{16}', module.PROJECT))
    return module


def size_bytes(value):
    number, unit = re.fullmatch(r'([0-9.]+)\s*([kKMGTPE]?i?B)', value.strip()).groups()
    return round(float(number) * (1024 if 'i' in unit else 1000) ** 'BKMGTPE'.index(unit[0].upper()))


def safe_metrics(raw):
    values = json.loads(raw)
    allowed = {'avg', 'med', 'p(95)', 'max', 'min', 'rate', 'count', 'value', 'passes', 'fails'}
    return {key: {k: v for k, v in (values.get(key) or {}).items()
                  if k in allowed and type(v) in (float, int) and math.isfinite(v)} for key in METRICS}


def summary(samples):
    result = {}
    for name in samples[0]['services']:
        result[name] = {}
        for metric in ('cpu_pct', 'mem_bytes'):
            vals = [row['services'][name][metric] for row in samples]
            result[name][metric] = {'mean': round(statistics.mean(vals), 3), 'max': max(vals)}
    return result


class Measurement:
    def __init__(self, p14, out, work):
        self.p, self.call, self.out, self.work = p14, p14.run, out, work
        self.project = p14.PROJECT
        self.image = 'resto-load:' + self.project
        self.tls = work / 'tls'
        self.tls.mkdir()
        (self.tls / 'trust.ini').write_bytes(b'curl.cainfo=/tmp/ca.pem\nopenssl.cafile=/tmp/ca.pem\n')
        overlay = work / 'measure.yml'
        overlay.write_bytes(OVERLAY.encode())
        self.original = ('docker', 'compose', '--env-file', self.tls / 'empty.env', '-p', self.project, *P14_FILES)
        self.compose = (*self.original, '-f', overlay.as_posix())
        self.armed = self.configured = self.measured = self.down = False
        self.ids = {}
        self.ws_ok = True
        self.stage = 'preflight'
        self.start = time.monotonic()
        # Keep subprocess settings private. Do not accept external integrations,
        # shell startup injection or a remote builder through inherited settings.
        for key in list(p14.SAFE):
            if key.upper().startswith(('BASH_ENV', 'BASH_FUNC_', 'ENV', 'CDPATH', 'BUILDX_', 'BUILDKIT_', 'BASHOPTS', 'SHELLOPTS')):
                del p14.SAFE[key]
        p14.SAFE.update(MSYS_NO_PATHCONV='1', MSYS2_ARG_CONV_EXCL='*', QR_HOST='load.test',
                        RESTO_HOST_MODE='domain', PLAY_STORE_URL='', APP_STORE_URL='', ANDROID_PACKAGE_ID='',
                        ANDROID_SIGNING_SHA256='', IOS_TEAM_ID='', IOS_BUNDLE_ID='')

    def emit(self, event, **fields):
        line = json.dumps(dict(event=event, t_s=round(time.monotonic() - self.start, 3), **fields), allow_nan=False)
        print(line, file=self.out, flush=True)

    def dc(self, *args, **kwargs):
        return self.call(*self.compose, *args, **kwargs)

    def validate(self, config):
        require(config['name'] == self.project and set(config['services']) == {*SERVICES, 'k6'})
        for kind in ('volumes', 'networks'):
            for key, spec in config[kind].items():
                require(spec['name'] == self.project + '_' + key and not spec.get('external'))
                require(not spec.get('driver_opts') and not spec.get('driver'))
        require(config['networks']['private']['internal'] and not config.get('secrets') and not config.get('configs'))
        for name, service in config['services'].items():
            require(set(service['networks']) == {'private'})
            require(not any(service.get(k) for k in ('ports', 'network_mode', 'privileged', 'container_name',
                    'volumes_from', 'devices', 'external_links', 'pid', 'ipc', 'cap_add', 'extra_hosts')))
            for mount in service.get('volumes', []):
                if mount['type'] == 'bind':
                    src = Path(mount['source']).resolve(strict=True)
                    require(mount.get('read_only') and (src.is_relative_to(self.tls) or src.is_relative_to(ROOT / 'infra')))
                else:
                    require(mount['type'] == 'volume' and mount['source'] in ('pgdata', 'redisdata', 'signals'))
            require(service.get('logging', {}).get('driver', 'none') in LOCAL_LOGS)
            if name in (*APPS, 'monitor'):
                require(service['image'] == self.image and not service['environment'].get('SENTRY_DSN'))
            if name in APPS:
                env = service['environment']
                require(env['DB_DATABASE'] == self.project and env['DB_HOST'] == 'db' and env['REDIS_HOST'] == 'redis')
        for path in ('backend/database/seeders', 'infra/load/seed.php', 'infra/staging/backup.sh'):
            require((ROOT / path).resolve(strict=True).is_relative_to(ROOT))
        require(not self.call('docker', 'image', 'ls', '-q', self.image))
        driver, cpus, memory = self.call('docker', 'info', '--format',
                                         '{{.LoggingDriver}} {{.NCPU}} {{.MemTotal}}').decode().split()
        require(driver in LOCAL_LOGS)
        self.emit('engine', logging_driver=driver, logical_cpus=int(cpus), memory_bytes=int(memory))
        self.configured = True

    def intercept(self, *args, **kwargs):
        # Execute P14 itself, including its identity, preflight, seed pipe,
        # reconciliation and finally. Fail closed if its Compose prefix changes.
        if args[:2] != ('docker', 'compose'):
            if args[:3] == ('docker', 'image', 'rm'):
                require(self.armed and self.down and args[3:] == (self.image,))
                return self.call(*args[:3], '--no-prune', self.image)
            return self.call(*args, **kwargs)
        require(args[:len(self.original)] == self.original)
        cmd = args[len(self.original):]
        if cmd == ('config', '--format', 'json'):
            result = self.dc(*cmd)
            self.validate(json.loads(result))
            return result
        require(self.configured)
        if cmd[0] == 'build':
            require(cmd == ('build', 'api-a'))
            self.armed = True
        require(self.armed)
        if cmd[0] == 'up' and 'gateway' in cmd:
            cmd = (*cmd, 'worker', 'monitor')
        if cmd[0] == 'run' and cmd[-1] == 'k6':
            require(not self.measured and kwargs['data'])
            return self.measure(cmd, **kwargs)
        result = self.dc(*cmd, **kwargs)
        if cmd[0] == 'down':
            self.down = True
        return result

    def containers(self):
        ids = self.call('docker', 'ps', '-aq', '--no-trunc', '--filter', self.p.LABEL).decode().splitlines()
        require(len(ids) == len(SERVICES) and all(re.fullmatch('[0-9a-f]{64}', i) for i in ids))
        # Select fields rather than persisting or printing inspect (contains credentials).
        fmt = ('{{.Id}} {{index .Config.Labels "com.docker.compose.service"}} {{.Image}} '
               '{{.HostConfig.LogConfig.Type}} {{.State.Running}} {{.RestartCount}} '
               '{{if .HostConfig.PortBindings}}1{{else}}0{{end}} {{len .NetworkSettings.Networks}} '
               '{{range $name, $_ := .NetworkSettings.Networks}}{{$name}}{{end}}')
        rows = self.call('docker', 'inspect', '--type', 'container', '--format', fmt, *ids).decode().splitlines()
        found = {}
        self.drivers, self.images = {}, {}
        for row in rows:
            cid, name, image, driver, running, restarts, ports, nets, network = row.split()
            require(name in SERVICES and cid in ids and re.fullmatch(r'sha256:[0-9a-f]{64}', image))
            require((running, restarts, ports, nets, network) == ('true', '0', '0', '1', self.project + '_private'))
            require(driver in LOCAL_LOGS)
            found[name], self.images[name], self.drivers[name] = cid, image, driver
        require(set(found) == set(SERVICES) and (not self.ids or self.ids == found))
        self.ids = found
        self.dc('exec', '-T', 'monitor', 'php', '/opt/resto/monitor.php', '--once')

    def image_sizes(self):
        images, layers, count = [], set(), 0
        for image in sorted(set(self.images.values())):
            info = self.call('docker', 'image', 'inspect', '--format', '{{.Size}} {{json .RootFS.Layers}}', image)
            size, raw = info.split(maxsplit=1)
            chain = json.loads(raw)
            count += len(chain)
            layers.update(chain)
            images.append({'services': sorted(n for n in SERVICES if self.images[n] == image),
                           'bytes': int(size), 'layers': len(chain)})
        total = sum(i['bytes'] for i in images)
        self.emit('images', runtime_only=True, unique_image_bytes=total, images=images,
                  unique_diff_ids=len(layers), repeated_layers=count - len(layers),
                  nonoverlap_bytes=total if count == len(layers) else None)

    def log_usage(self, name):
        driver, cid = self.drivers[name], self.ids[name]
        if driver == 'none':
            return {'driver': driver, 'active_file_bytes': 0, 'stream_bytes': 0}
        disk = None
        if os.name == 'posix' and driver in ('json-file', 'local'):
            path = Path(self.call('docker', 'inspect', '--format', '{{.LogPath}}', cid).decode())
            if path.is_absolute() and cid in path.parts:
                try:
                    disk = path.stat().st_size
                except OSError:
                    pass  # Engine VM or host permissions. Never mount Docker's data root.
        proc = subprocess.run(['docker', 'logs', cid], cwd=ROOT, env=self.p.SAFE, check=False, capture_output=True, timeout=20)
        payload = len(proc.stdout) + len(proc.stderr) if not proc.returncode else None
        require(payload is not None or disk is not None)
        return {'driver': driver, 'active_file_bytes': disk, 'stream_bytes': payload}

    def storage(self, phase):
        def execute(name, *args):
            return self.call('docker', 'exec', self.ids[name], *args)

        def du(name, path):
            return int(execute(name, 'du', '-sk', path).split()[0]) * 1024

        def redis(*args):
            return execute('redis', 'redis-cli', '--raw', *args).decode().splitlines()

        pg = execute('db', 'psql', '-X', '-U', 'resto_owner', '-d', self.project, '-Atc',
                     'SELECT pg_database_size(current_database())')
        mem = dict(line.split(':', 1) for line in redis('INFO', 'memory') if ':' in line)
        stats = redis('MEMORY', 'STATS')
        dbs = {0, 1} | {int(m[1]) for line in redis('INFO', 'keyspace') if (m := re.match(r'db(\d+):', line))}
        self.emit('storage', phase=phase, pg_database_bytes=int(pg),
                  redis_bytes={k: int(mem[k]) for k in ('used_memory', 'used_memory_rss', 'used_memory_peak')},
                  redis_total_allocated_bytes=int(stats[stats.index('total.allocated') + 1]),
                  redis_dbsize={str(i): int(redis('-n', str(i), 'DBSIZE')[0]) for i in sorted(dbs)},
                  volume_allocated_bytes={'pgdata': du('db', '/var/lib/postgresql/data'),
                      'redisdata': du('redis', '/data'), 'signals': du('monitor', '/opt/resto/signals')},
                  app_log_dir_allocated_bytes={n: du(n, '/app/storage/logs') for n in (*APPS, 'monitor')},
                  container_logs={n: self.log_usage(n) for n in SERVICES})

    def backup(self):
        driver = self.work / 'backup-driver.sh'
        driver.write_bytes(BACKUP.encode())
        folder = self.work / 'snapshot'
        self.call(shutil.which('bash'), driver.as_posix(), folder.as_posix(), self.project,
                  *(x.as_posix() if isinstance(x, Path) else x for x in self.compose))
        complete, = folder.glob('*/COMPLETE')
        files = complete.parent
        sizes = {name: (files / name).stat().st_size for name in ('database.dump', 'redis.rdb', 'SHA256SUMS', 'COMPLETE')}
        checksums = (files / 'SHA256SUMS').read_text().splitlines()
        require(len(checksums) == 2)
        for name in ('database.dump', 'redis.rdb'):
            digest = hashlib.sha256((files / name).read_bytes()).hexdigest()
            # GNU sha256sum uses either text or binary mode (notably Git Bash).
            require(sizes[name] and any(digest + mode + name in checksums for mode in ('  ', ' *')))
        self.emit('backup', verified=True, file_bytes=sizes, total_bytes=sum(sizes.values()))

    def sample(self, names=SERVICES):
        ids = {self.ids[n][:12]: n for n in names}
        start = time.monotonic()
        raw = self.call('docker', 'stats', '--no-stream', '--format', '{{.ID}} {{.CPUPerc}} {{.MemUsage}}',
                        *(self.ids[n] for n in names), timeout=20)
        data = {}
        for row in raw.decode().splitlines():
            cid, cpu, usage = row.split(maxsplit=2)
            mem = size_bytes(usage.split('/')[0])
            require(mem > 0 and re.fullmatch(r'[0-9.]+%', cpu))
            data[ids[cid[:12]]] = {'cpu_pct': float(cpu[:-1]), 'mem_bytes': mem}
        require(set(data) == set(names))
        if names == SERVICES:
            data['total'] = {k: round(sum(v[k] for v in data.values()), 3) for k in ('mem_bytes', 'cpu_pct')}
        return {'start_s': round(start - self.start, 3), 'end_s': round(time.monotonic() - self.start, 3),
                'services': data}

    def samples(self, phase, rows):
        require(rows)
        self.emit('stats', phase=phase, samples=rows, summary=summary(rows))

    def load(self, cmd, data, timeout):
        rows, errors, stop = [], [], threading.Event()

        def poll():
            try:
                while not stop.is_set():
                    row = self.sample()
                    if not stop.is_set():
                        rows.append(row)
            except FAILURES:
                errors.append(True)

        thread = threading.Thread(target=poll)
        started = time.monotonic()
        thread.start()
        try:
            proc = subprocess.run([*self.compose, *cmd], cwd=ROOT, env=self.p.SAFE,
                                  input=data, check=False, capture_output=True, timeout=timeout)
        finally:
            stop.set()
            elapsed = time.monotonic() - started
            thread.join()
        try:
            metrics = safe_metrics(proc.stdout)
        except (ValueError, AttributeError, TypeError):
            metrics = {}
        self.emit('k6', exit_code=proc.returncode, compose_elapsed_s=round(elapsed, 3), metrics=metrics)
        self.samples('load', rows)
        require(not errors and len(rows) >= 2)
        return proc.returncode, metrics

    def sockets(self, count):
        args = ['docker', 'exec', '-i', self.ids['monitor'], 'php', '-r', WS, str(count)]
        with subprocess.Popen(args, cwd=ROOT, env=self.p.SAFE, stdin=subprocess.PIPE,
                              stdout=subprocess.PIPE, stderr=subprocess.DEVNULL) as proc:
            timer = threading.Timer(60, proc.kill)
            timer.start()
            try:
                proc.stdin.write(self.p.SAFE['REVERB_APP_KEY'].encode() + b'\n')
                proc.stdin.flush()
                require(proc.stdout.readline().strip() == b'ready')
                time.sleep(1)
                rows = [self.sample(('reverb',)) for _ in range(3)]
                proc.stdin.write(b'finish\n')
                proc.stdin.flush()
                require(proc.stdout.readline().strip() == b'ok' and proc.wait(timeout=5) == 0)
                self.samples('wss_idle_' + str(count), rows)
            finally:
                timer.cancel()
                if proc.poll() is None:
                    proc.kill()

    def measure(self, cmd, **kwargs):
        self.stage = 'eight services'
        self.containers()
        self.image_sizes()
        self.stage = 'before'
        self.storage('before')
        self.stage = 'idle'
        self.samples('idle', [self.sample() for _ in range(4)])
        self.stage = 'k6 and stats'
        rc, metrics = self.load(cmd, **kwargs)
        self.stage = 'after'
        self.containers()
        self.storage('after')
        self.stage = 'backup'
        self.backup()
        self.stage = 'idle sockets'
        self.samples('wss_idle_0', [self.sample(('reverb',)) for _ in range(3)])
        for count in (20, 200):
            try:
                self.sockets(count)
            except FAILURES:
                self.ws_ok = False
                self.emit('wss_error', requested=count)
        self.containers()
        self.stage = 'k6 result'
        require(rc == 0 and all('p(95)' in metrics[k] for k in METRICS[5:]))
        require(all(metrics[k].get('rate') == 0 for k in ('http_req_failed', 'journey_failed')))
        self.measured = True
        self.stage = 'P14'
        return json.dumps(metrics).encode()

    def cleanup(self):
        # P14 owns normal teardown. Cover a failed build (before its try),
        # interrupted teardown or remaining one-off. Never prune the daemon.
        if not self.armed:
            return True
        if not self.down or not self.p.free():
            self.dc('down', '--volumes', '--timeout', '12')
        require(self.p.free())
        for cmd in [('volume', 'ls'), ('network', 'ls'), ('ps', '-a')]:
            fmt = '{{.Names}}' if cmd[0] == 'ps' else '{{.Name}}'
            require(self.project.encode() not in self.call('docker', *cmd, '--format', fmt))
        if self.call('docker', 'image', 'ls', '-q', self.image):
            self.call('docker', 'image', 'rm', '--no-prune', self.image)
        return not self.call('docker', 'image', 'ls', '-q', self.image)

    def run(self):
        self.emit('method', project=self.project, services=SERVICES, started_utc=time.strftime('%FT%TZ', time.gmtime()),
                  commands=['infra/load/run.py:exercise + private worker/monitor override',
                            'docker stats --no-stream --format "{{.ID}} {{.CPUPerc}} {{.MemUsage}}" <8 runtime IDs>',
                            'psql SELECT pg_database_size(current_database()); redis-cli INFO memory, MEMORY STATS, DBSIZE',
                            'docker image inspect Size,RootFS.Layers; du -sk; inspect LogPath; docker logs (length only)',
                            'compose run --rm k6 (unaltered journey.js; 200 x 3)',
                            'infra/staging/backup.sh (dump DB remapped); verify SHA256SUMS',
                            'monitor php TLS websocket via gateway, Reverb-only stats after handshake',
                            'compose down --volumes; check labels, names and temporary image tag'],
                  load_window='completed samples during compose run, includes runner overhead; CPU 100% = one logical core')
        self.p.run = self.intercept
        completed = clean = False
        self.stage = 'P14'
        try:
            self.p.exercise(self.tls)
            completed = self.measured and self.p.RESULT.get('removed', False)
        except INTERRUPTIBLE as exc:
            self.emit('error', stage=self.stage, p14_step=self.p.RESULT.get('step'), kind=type(exc).__name__,
                      exit_code=self.p.RESULT.get('exit'), diagnostics=self.p.RESULT.get('diagnostics', []))
        finally:
            self.p.run = self.call
            try:
                clean = self.cleanup()
            except INTERRUPTIBLE:
                clean = False
            self.emit('cleanup', armed=self.armed, verified=clean if self.armed else None)
        self.emit('result', p14_verified=completed, counts=self.p.RESULT.get('counts') if completed else None,
                  wss_verified=self.ws_ok and self.measured, docker_cleanup_verified=clean and self.armed)
        return completed and clean and self.ws_ok


def main():
    if sys.argv[1:] != ['--run']:
        print('Usage: python -IB infra/load/measure.py --run', file=sys.stderr)
        return 2
    sys.argv.pop()  # run.py requires no target or configuration arguments.
    if hasattr(signal, 'SIGTERM'):
        signal.signal(signal.SIGTERM, signal.default_int_handler)
    os.umask(0o077)
    p14 = load_p14()
    temp = Path(tempfile.gettempdir()).resolve()
    require(not temp.is_relative_to(ROOT))
    report = temp / ('vps_measure-' + p14.PROJECT + '.jsonl')
    with report.open('x', encoding='utf-8') as out:
        print(json.dumps({'report': str(report)}), flush=True)
        with tempfile.TemporaryDirectory(prefix=p14.PROJECT, dir=temp) as tmp:
            ok = Measurement(p14, out, Path(tmp)).run()
        print(json.dumps({'event': 'finished', 'temp_removed': not Path(tmp).exists(), 'passed': ok}), file=out)
    print(json.dumps({'passed': ok}))
    return 0 if ok else 1


if __name__ == '__main__':
    try:
        code = main()
    except INTERRUPTIBLE as exc:
        print(json.dumps({'passed': False, 'failure': type(exc).__name__}))
        code = 1
    sys.exit(code)
