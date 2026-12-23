#!/usr/bin/env python3
"""Run a fail-closed rules smoke test against a local demo emulator only."""
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import urllib.error
import urllib.request

ROOT = Path(__file__).resolve().parent.parent
BASE = 'http://127.0.0.1:18080/v1/projects/demo-thawabiti/databases/(default)/documents'


def denied(path, method, body=None):
    data = None if body is None else json.dumps(body).encode()
    request = urllib.request.Request(BASE + path, data=data, method=method,
                                     headers={'Content-Type': 'application/json'})
    try:
        with urllib.request.urlopen(request, timeout=5):
            pass
    except urllib.error.HTTPError as error:
        if error.code == 403:
            return
        raise
    raise AssertionError(f'{method} {path} unexpectedly permitted')


def main():
    if sys.argv[1:] == ['--child']:
        denied('/owners/example/sync_state/current', 'GET')
        denied('/owners/example/sync_state/current', 'PATCH', {'fields': {}})
        denied('/owners/example/generations/g1/constants/c1', 'GET')
        denied('/owners/example/backups/b1/chunks/c1', 'PATCH', {'fields': {}})
        print('PASS: anonymous state, generation and backup access denied')
        return
    if sys.argv[1:]:
        raise SystemExit('Unexpected arguments')
    with tempfile.TemporaryDirectory(prefix='thawabiti-emulator-') as temp:
        config = Path(temp) / 'firebase.json'
        config.write_text(json.dumps({'firestore': {'rules': str(ROOT / 'security/firestore_deny_baseline.rules')},
                                      'emulators': {'firestore': {'host': '127.0.0.1', 'port': 18080}, 'ui': {'enabled': False}}}))
        result = subprocess.run(['firebase', 'emulators:exec', '--config', str(config), '--only', 'firestore',
                                 '--project', 'demo-thawabiti', f'{sys.executable} {Path(__file__).resolve()} --child'], cwd=temp)
        raise SystemExit(result.returncode)


if __name__ == '__main__':
    main()
