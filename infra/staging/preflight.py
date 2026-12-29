"""Validate staging-only settings on stdin. Never emit resolved configuration."""
import base64
import ipaddress
import json
import re
import ssl
import subprocess
import sys
from pathlib import Path


def valid_host(host):
    if re.fullmatch(r'[0-9.]+', host):
        try:
            address = ipaddress.IPv4Address(host)
        except ValueError:
            return False
        return str(address) == host and not (
            address.is_loopback or address.is_multicast or address.is_link_local
            or address.is_unspecified or address.is_reserved
        )
    return (len(host) < 254 and '.' in host and not host.split('.')[-1].isdigit()
            and all(re.fullmatch('[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?', part) for part in host.split('.')))


def verify_tls(host, tls):
    chain = tls / 'fullchain.pem'
    key = tls / 'privkey.pem'
    if chain.is_symlink() or key.is_symlink() or key.stat().st_mode & 0o077:
        return False
    # Check the private key matches, then verify the leaf, identity and chain
    # against the operator host's trust store. Never print certificate data.
    ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER).load_cert_chain(chain, key, password=b'')
    identity = '-verify_ip' if re.fullmatch(r'[0-9.]+', host) else '-verify_hostname'
    return subprocess.run(
        ['openssl', 'verify', '-purpose', 'sslserver', identity, host, '-untrusted', chain, chain],
        stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
        timeout=10, check=False,
    ).returncode == 0


def valid_sms(app):
    driver = app['SMS_DRIVER']
    if driver == 'none':
        return True
    if driver != 'telegram':
        return False
    token = app.get('SMS_API_KEY', '')
    chat_id = app.get('SMS_SENDER_ID', '')
    allowlist = app.get('SMS_ALLOWLIST', '').strip()
    if not (re.fullmatch(r'[0-9]+:[A-Za-z0-9_-]{20,}', token)
            and re.fullmatch(r'-?[1-9][0-9]{4,19}', chat_id)):
        return False
    if allowlist:
        phones = [p.strip() for p in allowlist.split(',') if p.strip()]
        if not phones or not all(re.fullmatch(r'\+994[1-9][0-9]{8}', p) for p in phones):
            return False
    return True


def valid(services, check_tls=False):
    app = services['api-a']['environment']
    monitor = services['monitor']['environment']
    gateway = services['gateway']
    host = monitor['STAGING_HOST']
    mode = gateway['environment']['RESTO_HOST_MODE']
    expected = 'ipv4' if re.fullmatch(r'[0-9.]+', host) else 'domain'
    passwords = [app[key] for key in ('DB_PASSWORD', 'REDIS_PASSWORD', 'REVERB_APP_SECRET', 'PAYMENT_WEBHOOK_SECRET')]
    passwords.append(services['db']['environment']['POSTGRES_PASSWORD'])
    tls = next(Path(v['source']) for v in gateway['volumes'] if v['target'] == '/etc/resto-tls')
    return (
        app['APP_ENV'] == 'staging' and app['APP_DEBUG'] == 'false'
        and app['PAYMENT_DRIVER'] == 'fake' and valid_sms(app)
        and app['PUSH_DRIVER'] == 'none'
        and app['APP_KEY'].startswith('base64:') and len(base64.b64decode(app['APP_KEY'][7:], validate=True)) == 32
        and len(set(passwords)) == len(passwords)
        and all(re.fullmatch('[0-9a-f]{64}', value) for value in passwords)
        and re.fullmatch('[a-zA-Z0-9_-]{12,80}', app['REVERB_APP_KEY'])
        and mode in ('auto', expected)
        and valid_host(host) and host == app['REVERB_HOST'] == gateway['environment']['STAGING_HOST']
        and app['REVERB_PORT'] == '9443' and app['REVERB_STAGING_GATEWAY'] == 'true'
        and app['SENTRY_DSN'] == monitor['SENTRY_DSN'] and app['SENTRY_STAGING_RELAY'] == 'true'
        and (not monitor['SENTRY_DSN'] or re.fullmatch(
            r'https://[a-zA-Z0-9]{1,128}@[a-zA-Z0-9.-]{1,253}/[1-9][0-9]{0,19}', monitor['SENTRY_DSN']))
        and str(tls.resolve()).startswith('/etc/resto/')
        and all((tls / f).is_file() for f in ['fullchain.pem', 'privkey.pem'])
        and all(not cfg.get('ports') for name, cfg in services.items() if name != 'gateway')
        and len(gateway['ports']) == 1 and gateway['ports'][0]['target'] == 8443
        and (not check_tls or verify_tls(host, tls))
    )


try:
    ok = valid(json.load(sys.stdin)['services'], check_tls='--verify-tls' in sys.argv[1:])
except (KeyError, ValueError, OSError, StopIteration, TypeError, AttributeError, subprocess.TimeoutExpired):
    ok = False
if not ok:
    sys.exit('Invalid staging settings. Check private environment, TLS and Sentry configuration.')
