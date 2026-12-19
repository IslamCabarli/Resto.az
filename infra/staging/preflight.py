"""Validate staging-only settings on stdin. Never emit resolved configuration."""
import base64
import json
import re
import sys
from pathlib import Path


def valid(services):
    app = services['api-a']['environment']
    monitor = services['monitor']['environment']
    gateway = services['gateway']
    host = monitor['STAGING_HOST']
    passwords = [app[key] for key in ('DB_PASSWORD', 'REDIS_PASSWORD', 'REVERB_APP_SECRET', 'PAYMENT_WEBHOOK_SECRET')]
    passwords.append(services['db']['environment']['POSTGRES_PASSWORD'])
    tls = next(Path(v['source']) for v in gateway['volumes'] if v['target'] == '/etc/resto-tls')
    return (
        app['APP_ENV'] == 'staging' and app['APP_DEBUG'] == 'false'
        and app['PAYMENT_PROVIDER'] == 'fake' and app['SMS_DRIVER'] == 'unavailable'
        and app['APP_KEY'].startswith('base64:') and len(base64.b64decode(app['APP_KEY'][7:], validate=True)) == 32
        and len(set(passwords)) == len(passwords)
        and all(re.fullmatch('[0-9a-f]{64}', value) for value in passwords)
        and re.fullmatch('[a-zA-Z0-9_-]{12,80}', app['REVERB_APP_KEY'])
        and len(host) < 254 and '.' in host and host == app['REVERB_HOST']
        and all(re.fullmatch('[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?', part) for part in host.split('.'))
        and re.fullmatch(r'https://[A-Za-z0-9]+@[a-zA-Z0-9.-]+/[0-9]+', monitor['SENTRY_DSN'])
        and str(tls.resolve()).startswith('/etc/resto/')
        and all((tls / f).is_file() for f in ['fullchain.pem', 'privkey.pem'])
        and all(not cfg.get('ports') for name, cfg in services.items() if name != 'gateway')
        and len(gateway['ports']) == 1 and gateway['ports'][0]['target'] == 8443
    )


try:
    ok = valid(json.load(sys.stdin)['services'])
except (KeyError, ValueError, OSError, StopIteration, TypeError, AttributeError):
    ok = False
if not ok:
    sys.exit('Invalid staging settings. Check private environment, TLS and Sentry configuration.')
