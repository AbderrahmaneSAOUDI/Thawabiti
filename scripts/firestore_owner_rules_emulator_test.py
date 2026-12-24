#!/usr/bin/env python3
"""Test owner/read-only rules using only local Auth and Firestore emulators."""

import json
from pathlib import Path
import subprocess
import sys
import tempfile
import urllib.error
import urllib.request

ROOT = Path(__file__).resolve().parent.parent
PROJECT = 'demo-thawabiti'
AUTH = 'http://127.0.0.1:19099/identitytoolkit.googleapis.com/v1'
FIRESTORE = f'http://127.0.0.1:18080/v1/projects/{PROJECT}/databases/(default)/documents'


def request(url, method, body=None, token=None):
    data = None if body is None else json.dumps(body).encode()
    headers = {'Content-Type': 'application/json'}
    if token is not None:
        headers['Authorization'] = 'Bearer ' + token
    req = urllib.request.Request(url, data=data, method=method, headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=15) as response:
            return response.status, json.load(response)
    except urllib.error.HTTPError as error:
        return error.code, None


def expect(status, expected, description):
    if status != expected:
        raise AssertionError(f'{description}: expected HTTP {expected}, got {status}')


def child():
    users = []
    for name in ('owner', 'other'):
        status, user = request(AUTH + '/accounts:signUp?key=demo-key', 'POST',
                               {'email': name + '@example.invalid', 'password': 'synthetic-password', 'returnSecureToken': True})
        expect(status, 200, 'synthetic signup')
        users.append(user)
    owner, other = users
    owner_uid, owner_token, other_token = owner['localId'], owner['idToken'], other['idToken']
    template = (ROOT / 'security/firestore_owner_readonly.rules.template').read_text()
    rules = template.replace('__APPROVED_OWNER_UID__', json.dumps(owner_uid))
    status, _ = request(f'http://127.0.0.1:18080/emulator/v1/projects/{PROJECT}:securityRules', 'PUT',
                        {'rules': {'files': [{'name': 'firestore.rules', 'content': rules}]}})
    expect(status, 200, 'load synthetic rules')
    base = '/owners/' + owner_uid
    state = base + '/sync_state/current'
    active = base + '/generations/active/constants/c1'
    staging = base + '/generations/staging/constants/c1'
    backup = base + '/backups/b1/chunks/c1'
    for path, fields in ((state, {'active_generation': {'stringValue': 'active'}}),
                         (active, {'example': {'booleanValue': True}}),
                         (staging, {'example': {'booleanValue': True}}),
                         (backup, {'example': {'booleanValue': True}})):
        status, _ = request(FIRESTORE + path, 'PATCH', {'fields': fields}, 'owner')
        expect(status, 200, 'seed synthetic fixture')
    for path, token, wanted, desc in ((state, owner_token, 200, 'owner state'),
                                      (active, owner_token, 200, 'owner active'),
                                      (backup, owner_token, 200, 'owner backup'),
                                      (staging, owner_token, 403, 'owner staging'),
                                      (active, other_token, 403, 'other user'),
                                      (backup, other_token, 403, 'other user backup'),
                                      (state, None, 403, 'anonymous'),
                                      (base + '/generations/active/unknown/x', owner_token, 403, 'unknown collection'),
                                      ('/owners/' + other['localId'] + '/sync_state/current', owner_token, 403, 'cross-owner')):
        status, _ = request(FIRESTORE + path, 'GET', token=token)
        expect(status, wanted, desc)
    for path in (state, active, staging, backup, base + '/generations/active/sync_operations/fake'):
        status, _ = request(FIRESTORE + path, 'PATCH', {'fields': {}}, owner_token)
        expect(status, 403, 'unimplemented protocol write')
    status, _ = request(FIRESTORE + base + '/generations/active/tombstones/t1', 'DELETE', token=owner_token)
    expect(status, 403, 'tombstone deletion')
    status, _ = request(FIRESTORE + state, 'PATCH', {'fields': {'active_generation': {'stringValue': 'staging'}}}, 'owner')
    expect(status, 200, 'synthetic generation activation')
    status, _ = request(FIRESTORE + active, 'GET', token=owner_token)
    expect(status, 403, 'previous generation after activation')
    status, _ = request(FIRESTORE + staging, 'GET', token=owner_token)
    expect(status, 200, 'newly active generation')
    print('PASS: owner active and backup reads; other users, staging and protocol writes denied')


def main():
    if sys.argv[1:] == ['--child']:
        child()
        return
    if sys.argv[1:]:
        raise SystemExit('Unexpected arguments')
    with tempfile.TemporaryDirectory(prefix='thawabiti-emulator-') as temp:
        config = Path(temp) / 'firebase.json'
        config.write_text(json.dumps({'firestore': {'rules': str(ROOT / 'security/firestore_deny_baseline.rules')},
                                      'emulators': {'firestore': {'host': '127.0.0.1', 'port': 18080},
                                                    'auth': {'host': '127.0.0.1', 'port': 19099}, 'ui': {'enabled': False}}}))
        command = f'{sys.executable} {Path(__file__).resolve()} --child'
        result = subprocess.run(['firebase', 'emulators:exec', '--config', str(config), '--only', 'auth,firestore',
                                 '--project', PROJECT, command], cwd=temp)
        raise SystemExit(result.returncode)


if __name__ == '__main__':
    main()
