#!/usr/bin/env python3
"""Permanent Auth + Firestore Emulator tests for TRSP v1 security rules."""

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
EMULATOR = 'http://127.0.0.1:18080'
DOC_ROOT = f'projects/{PROJECT}/databases/(default)/documents'
FIRESTORE = f'{EMULATOR}/v1/{DOC_ROOT}'


def s(v):
    return {'stringValue': v}


def i(v):
    return {'integerValue': str(v)}


def n():
    return {'nullValue': None}


def request(url, method, body=None, token=None):
    data = None if body is None else json.dumps(body).encode()
    headers = {'Content-Type': 'application/json'}
    if token is not None:
        headers['Authorization'] = 'Bearer ' + token
    req = urllib.request.Request(url, data=data, method=method, headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=15) as response:
            raw = response.read().decode()
            return response.status, (json.loads(raw) if raw else None)
    except urllib.error.HTTPError as error:
        raw = error.read().decode()
        return error.code, raw


def expect(status, expected, desc, payload=None):
    if status != expected:
        raise AssertionError(f'{desc}: expected HTTP {expected}, got {status}: {payload}')


def commit(writes, token):
    return request(f'{FIRESTORE}:commit', 'POST', {'writes': writes}, token)


def update_write(path, fields, masks=None):
    w = {'update': {'name': f'{DOC_ROOT}{path}', 'fields': fields}}
    if masks is not None:
        w['updateMask'] = {'fieldPaths': masks}
    return w


def delete_write(path):
    return {'delete': f'{DOC_ROOT}{path}'}


def state_tick_write(base, rev, updated_at=1797721200000, min_rev=0):
    return update_write(
        f'{base}/sync_state/current',
        {'cloud_revision': i(rev), 'min_available_revision': i(min_rev), 'updated_at': i(updated_at)},
        ['cloud_revision', 'min_available_revision', 'updated_at'],
    )


def op_doc(op_id, gen, rev, entity_type, entity_key, op_type, ts=1797721200000):
    return {
        'operation_id': s(op_id),
        'device_id': s('dev-1'),
        'entity_type': s(entity_type),
        'entity_key': s(entity_key),
        'operation_type': s(op_type),
        'data_generation': s(gen),
        'cloud_revision': i(rev),
        'created_at': i(ts),
    }


def child():
    users = []
    for name in ('owner', 'other'):
        status, user = request(
            AUTH + '/accounts:signUp?key=demo-key',
            'POST',
            {
                'email': name + '@example.invalid',
                'password': 'synthetic-password',
                'returnSecureToken': True,
            },
        )
        expect(status, 200, 'synthetic signup', user)
        users.append(user)
    owner, other = users
    owner_uid, owner_token, other_token = owner['localId'], owner['idToken'], other['idToken']

    template = (ROOT / 'security/firestore_trsp_v1.rules.template').read_text()
    rules = template.replace('__APPROVED_OWNER_UID__', json.dumps(owner_uid))
    status, body = request(
        f'{EMULATOR}/emulator/v1/projects/{PROJECT}:securityRules',
        'PUT',
        {'rules': {'files': [{'name': 'firestore.rules', 'content': rules}]}},
    )
    expect(status, 200, 'load TRSP v1 rules', body)

    base = f'/owners/{owner_uid}'
    cid = '00000000-0000-4000-8000-000000000001'
    t0 = 1797721200000  # 2026-12-20 00:00:00 UTC+01:00
    g1 = f'{base}/generations/gen-1'
    g2 = f'{base}/generations/gen-2'

    # 1. Bootstrap sync_state/current (bad revision denied, valid allowed).
    bad_state = {
        'active_generation': s('gen-1'),
        'cloud_revision': i(1),
        'min_available_revision': i(0),
        'cloud_schema_version': i(1),
        'sync_protocol_version': i(1),
        'maintenance_state': s('Idle'),
        'updated_at': i(t0),
    }
    st, b = commit([update_write(f'{base}/sync_state/current', bad_state)], owner_token)
    expect(st, 403, 'reject nonzero bootstrap revision', b)

    good_state = {**bad_state, 'cloud_revision': i(0)}
    st, b = commit([update_write(f'{base}/sync_state/current', good_state)], owner_token)
    expect(st, 200, 'bootstrap sync_state/current', b)

    # 2. Other user & anonymous denied.
    st, b = request(f'{FIRESTORE}{base}/sync_state/current', 'GET', token=other_token)
    expect(st, 403, 'other user read state', b)
    st, b = request(f'{FIRESTORE}{base}/sync_state/current', 'GET', token=None)
    expect(st, 403, 'anonymous read state', b)

    # 3. Atomic create constant + criteria #1 + sync_operation + revision tick.
    constant_fields = {
        'id': s(cid),
        'name': s('قراءة'),
        'activation_at': i(t0),
        'last_version_no': i(1),
        'created_at': i(t0),
        'updated_at': i(t0),
        'last_operation_id': s('op-1'),
    }
    criteria_fields = {
        'constant_id': s(cid),
        'version_no': i(1),
        'measurement_type': s('count'),
        'comparison_type': s('atLeast'),
        'target_value': i(10),
        'target_minute': n(),
        'unit': s('pages'),
        'recurrence_type': s('daily'),
        'weekdays_mask': n(),
        'weekly_quota': n(),
        'effective_at': i(t0),
        'created_at': i(t0),
        'updated_at': i(t0),
        'last_operation_id': s('op-1'),
    }
    st, b = commit(
        [
            update_write(f'{g1}/constants/{cid}', constant_fields),
            update_write(f'{g1}/criteria_versions/{cid}__1', criteria_fields),
            update_write(f'{g1}/sync_operations/op-1', op_doc('op-1', 'gen-1', 1, 'daily_constants', cid, 'create', t0)),
            state_tick_write(base, 1, t0),
        ],
        owner_token,
    )
    expect(st, 200, 'atomic constant create', b)

    # 4. Replay of op-1 rejected; write without op rejected.
    st, b = commit(
        [
            update_write(f'{g1}/sync_operations/op-1', op_doc('op-1', 'gen-1', 2, 'daily_constants', cid, 'details', t0)),
            state_tick_write(base, 2, t0),
        ],
        owner_token,
    )
    expect(st, 403, 'reject op replay', b)

    st, b = commit(
        [update_write(f'{g1}/constants/{cid}', {**constant_fields, 'name': s('hacked')})],
        owner_token,
    )
    expect(st, 403, 'reject domain write without op', b)

    # 5. Reject impossible logical date and invalid criteria atLeast=0.
    st, b = commit(
        [
            update_write(
                f'{g1}/daily_records/{cid}__2026-02-30',
                {
                    'constant_id': s(cid),
                    'logical_date': s('2026-02-30'),
                    'measurement_type': s('count'),
                    'actual_value': i(1),
                    'occurred_at': n(),
                    'violation_recorded': n(),
                    'abstinence_confirmed_at': n(),
                    'recorded_at': i(t0),
                    'updated_at': i(t0),
                    'last_operation_id': s('op-bad-date'),
                },
            ),
            update_write(
                f'{g1}/sync_operations/op-bad-date',
                op_doc('op-bad-date', 'gen-1', 2, 'daily_records', f'{cid}__2026-02-30', 'put', t0),
            ),
            state_tick_write(base, 2, t0),
        ],
        owner_token,
    )
    expect(st, 403, 'reject impossible date 2026-02-30', b)

    # 6. Time checkpoint monotonic enforcement and delete denial.
    st, b = commit(
        [
            update_write(
                f'{g1}/time_checkpoint/1',
                {'id': i(1), 'accepted_through': i(t0), 'last_operation_id': s('op-2')},
            ),
            update_write(f'{g1}/sync_operations/op-2', op_doc('op-2', 'gen-1', 2, 'time_checkpoint', '1', 'put', t0)),
            state_tick_write(base, 2, t0),
        ],
        owner_token,
    )
    expect(st, 200, 'set time_checkpoint', b)

    st, b = commit(
        [
            update_write(
                f'{g1}/time_checkpoint/1',
                {'id': i(1), 'accepted_through': i(t0 - 86400000), 'last_operation_id': s('op-3')},
            ),
            update_write(f'{g1}/sync_operations/op-3', op_doc('op-3', 'gen-1', 3, 'time_checkpoint', '1', 'put', t0)),
            state_tick_write(base, 3, t0),
        ],
        owner_token,
    )
    expect(st, 403, 'reject checkpoint downgrade', b)

    st, b = commit([delete_write(f'{g1}/time_checkpoint/1')], owner_token)
    expect(st, 403, 'reject checkpoint delete', b)

    # 7. Constant tombstone blocks resurrection & prevents tombstone deletion.
    st, b = commit(
        [
            update_write(
                f'{g1}/tombstones/daily_constants__{cid}',
                {
                    'entity_type': s('daily_constants'),
                    'entity_key': s(cid),
                    'deletion_revision': i(3),
                    'operation_id': s('op-del'),
                    'deleted_at': i(t0),
                    'data_generation': s('gen-1'),
                },
            ),
            update_write(f'{g1}/sync_operations/op-del', op_doc('op-del', 'gen-1', 3, 'daily_constants', cid, 'delete', t0)),
            state_tick_write(base, 3, t0),
        ],
        owner_token,
    )
    expect(st, 200, 'commit constant tombstone', b)

    st, b = commit([delete_write(f'{g1}/tombstones/daily_constants__{cid}')], owner_token)
    expect(st, 403, 'reject constant tombstone deletion', b)

    st, b = commit(
        [
            update_write(f'{g1}/constants/{cid}', {**constant_fields, 'name': s('zombie'), 'last_operation_id': s('op-zombie')}),
            update_write(f'{g1}/sync_operations/op-zombie', op_doc('op-zombie', 'gen-1', 4, 'daily_constants', cid, 'update', t0)),
            state_tick_write(base, 4, t0),
        ],
        owner_token,
    )
    expect(st, 403, 'reject resurrection after tombstone', b)

    # 8. Cascade delete allowed after tombstone.
    st, b = commit([delete_write(f'{g1}/criteria_versions/{cid}__1'), delete_write(f'{g1}/constants/{cid}')], owner_token)
    expect(st, 200, 'allow tombstoned cascade cleanup', b)

    # 9. Clock probe server timestamp contract.
    st, b = commit(
        [{'update': {'name': f'{DOC_ROOT}{base}/clock_probe/p1', 'fields': {}}, 'updateTransforms': [{'fieldPath': 'server_time', 'setToServerValue': 'REQUEST_TIME'}]}],
        owner_token,
    )
    expect(st, 200, 'allow clock_probe REQUEST_TIME', b)

    st, b = commit([update_write(f'{base}/clock_probe/p1', {'server_time': i(t0)})], owner_token)
    expect(st, 403, 'reject client-supplied clock_probe timestamp', b)

    # 10. Restore lifecycle: Idle -> Restoring -> abort -> Restoring -> Switching -> promote -> cleanup.
    st, b = commit(
        [update_write(f'{base}/sync_state/current', {'maintenance_state': s('Restoring'), 'staging_generation': s('gen-2'), 'updated_at': i(t0)}, ['maintenance_state', 'staging_generation', 'updated_at'])],
        owner_token,
    )
    expect(st, 200, 'enter Restoring', b)

    # Abort back to Idle keeps gen-1.
    st, b = commit(
        [update_write(f'{base}/sync_state/current', {'maintenance_state': s('Idle'), 'staging_generation': n(), 'updated_at': i(t0)}, ['maintenance_state', 'staging_generation', 'updated_at'])],
        owner_token,
    )
    expect(st, 200, 'abort restore to Idle', b)

    # Re-enter Restoring, seed staging, switch, promote, then delete old gen-1 op.
    st, b = commit(
        [update_write(f'{base}/sync_state/current', {'maintenance_state': s('Restoring'), 'staging_generation': s('gen-2'), 'updated_at': i(t0)}, ['maintenance_state', 'staging_generation', 'updated_at'])],
        owner_token,
    )
    expect(st, 200, 're-enter Restoring', b)
    st, b = commit(
        [update_write(f'{g2}/constants/{cid}', {**constant_fields, 'last_operation_id': s('op-restore')})],
        owner_token,
    )
    expect(st, 200, 'seed staging constant', b)
    st, b = commit(
        [update_write(f'{base}/sync_state/current', {'maintenance_state': s('Switching'), 'updated_at': i(t0)}, ['maintenance_state', 'updated_at'])],
        owner_token,
    )
    expect(st, 200, 'enter Switching', b)
    st, b = commit(
        [update_write(f'{base}/sync_state/current', {'active_generation': s('gen-2'), 'staging_generation': n(), 'maintenance_state': s('Idle'), 'cloud_revision': i(4), 'updated_at': i(t0)}, ['active_generation', 'staging_generation', 'maintenance_state', 'cloud_revision', 'updated_at'])],
        owner_token,
    )
    expect(st, 200, 'promote gen-2', b)
    st, b = commit([delete_write(f'{g1}/sync_operations/op-1')], owner_token)
    expect(st, 200, 'delete inactive gen-1 op', b)

    # 10b. Gap regressions in gen-2: repeated same-day delete & standalone future criteria cancel.
    cid2 = '00000000-0000-4000-8000-000000000002'
    c2_fields = {**constant_fields, 'id': s(cid2), 'last_version_no': i(2), 'last_operation_id': s('g2-op-5')}
    v1_fields = {**criteria_fields, 'constant_id': s(cid2), 'version_no': i(1), 'last_operation_id': s('g2-op-5')}
    v2_fields = {**criteria_fields, 'constant_id': s(cid2), 'version_no': i(2), 'effective_at': i(t0 + 86400000), 'last_operation_id': s('g2-op-5')}
    st, b = commit(
        [
            update_write(f'{g2}/constants/{cid2}', c2_fields),
            update_write(f'{g2}/criteria_versions/{cid2}__1', v1_fields),
            update_write(f'{g2}/criteria_versions/{cid2}__2', v2_fields),
            update_write(f'{g2}/sync_operations/g2-op-5', op_doc('g2-op-5', 'gen-2', 5, 'daily_constants', cid2, 'create', t0)),
            state_tick_write(base, 5, t0),
        ],
        owner_token,
    )
    expect(st, 200, 'seed gen-2 constant with v1 and v2', b)

    # First delete -> re-record -> second delete of the exact same day (min_available_revision == 0).
    rec_key = f'{cid2}__2026-12-20'
    rec_fields = {
        'constant_id': s(cid2),
        'logical_date': s('2026-12-20'),
        'measurement_type': s('count'),
        'actual_value': i(3),
        'occurred_at': n(),
        'violation_recorded': n(),
        'abstinence_confirmed_at': n(),
        'recorded_at': i(t0),
        'updated_at': i(t0),
        'last_operation_id': s('g2-op-6'),
    }
    st, b = commit(
        [
            update_write(f'{g2}/daily_records/{rec_key}', rec_fields),
            update_write(f'{g2}/sync_operations/g2-op-6', op_doc('g2-op-6', 'gen-2', 6, 'daily_records', rec_key, 'put', t0)),
            state_tick_write(base, 6, t0),
        ],
        owner_token,
    )
    expect(st, 200, 'record day 2026-12-20', b)
    st, b = commit(
        [
            delete_write(f'{g2}/daily_records/{rec_key}'),
            update_write(f'{g2}/tombstones/daily_records__{rec_key}__7', {'entity_type': s('daily_records'), 'entity_key': s(rec_key), 'deletion_revision': i(7), 'operation_id': s('g2-op-7'), 'deleted_at': i(t0), 'data_generation': s('gen-2')}),
            update_write(f'{g2}/sync_operations/g2-op-7', op_doc('g2-op-7', 'gen-2', 7, 'daily_records', rec_key, 'delete', t0)),
            state_tick_write(base, 7, t0),
        ],
        owner_token,
    )
    expect(st, 200, 'first delete of 2026-12-20', b)
    st, b = commit(
        [
            update_write(f'{g2}/daily_records/{rec_key}', {**rec_fields, 'actual_value': i(5), 'last_operation_id': s('g2-op-8')}),
            update_write(f'{g2}/sync_operations/g2-op-8', op_doc('g2-op-8', 'gen-2', 8, 'daily_records', rec_key, 'put', t0)),
            state_tick_write(base, 8, t0),
        ],
        owner_token,
    )
    expect(st, 200, 're-record 2026-12-20', b)
    # Unversioned tombstone rejected.
    st, b = commit(
        [
            delete_write(f'{g2}/daily_records/{rec_key}'),
            update_write(f'{g2}/tombstones/daily_records__{rec_key}', {'entity_type': s('daily_records'), 'entity_key': s(rec_key), 'deletion_revision': i(9), 'operation_id': s('g2-op-9-bad'), 'deleted_at': i(t0), 'data_generation': s('gen-2')}),
            update_write(f'{g2}/sync_operations/g2-op-9-bad', op_doc('g2-op-9-bad', 'gen-2', 9, 'daily_records', rec_key, 'delete', t0)),
            state_tick_write(base, 9, t0),
        ],
        owner_token,
    )
    expect(st, 403, 'reject unversioned record tombstone', b)
    # Second revision-qualified delete succeeds without collision.
    st, b = commit(
        [
            delete_write(f'{g2}/daily_records/{rec_key}'),
            update_write(f'{g2}/tombstones/daily_records__{rec_key}__9', {'entity_type': s('daily_records'), 'entity_key': s(rec_key), 'deletion_revision': i(9), 'operation_id': s('g2-op-9'), 'deleted_at': i(t0), 'data_generation': s('gen-2')}),
            update_write(f'{g2}/sync_operations/g2-op-9', op_doc('g2-op-9', 'gen-2', 9, 'daily_records', rec_key, 'delete', t0)),
            state_tick_write(base, 9, t0),
        ],
        owner_token,
    )
    expect(st, 200, 'second delete of 2026-12-20 within 90 days', b)

    # Standalone v1 criteria deletion rejected; standalone v2 cancel succeeds.
    st, b = commit(
        [
            delete_write(f'{g2}/criteria_versions/{cid2}__1'),
            update_write(f'{g2}/tombstones/criteria_versions__{cid2}__1__10', {'entity_type': s('criteria_versions'), 'entity_key': s(f'{cid2}__1'), 'deletion_revision': i(10), 'operation_id': s('g2-op-10-bad'), 'deleted_at': i(t0), 'data_generation': s('gen-2')}),
            update_write(f'{g2}/sync_operations/g2-op-10-bad', op_doc('g2-op-10-bad', 'gen-2', 10, 'criteria_versions', f'{cid2}__1', 'cancel', t0)),
            state_tick_write(base, 10, t0),
        ],
        owner_token,
    )
    expect(st, 403, 'reject standalone v1 criteria delete', b)

    st, b = commit(
        [
            delete_write(f'{g2}/criteria_versions/{cid2}__2'),
            update_write(f'{g2}/tombstones/criteria_versions__{cid2}__2__10', {'entity_type': s('criteria_versions'), 'entity_key': s(f'{cid2}__2'), 'deletion_revision': i(10), 'operation_id': s('g2-op-10'), 'deleted_at': i(t0), 'data_generation': s('gen-2')}),
            update_write(f'{g2}/sync_operations/g2-op-10', op_doc('g2-op-10', 'gen-2', 10, 'criteria_versions', f'{cid2}__2', 'cancel', t0)),
            state_tick_write(base, 10, t0),
        ],
        owner_token,
    )
    expect(st, 200, 'allow standalone future criteria v2 cancel', b)

    # 11. Backup manifest lifecycle + chunk size cap.
    bpath = f'{base}/backups/b1'
    st, b = commit(
        [
            update_write(
                bpath,
                {
                    'backup_id': s('b1'),
                    'backup_type': s('manual'),
                    'backup_format_version': i(1),
                    'schema_version': i(1),
                    'source_generation': s('gen-2'),
                    'source_revision': i(4),
                    'created_at': i(t0),
                    'status': s('Preparing'),
                    'chunk_count': i(0),
                    'total_bytes': i(0),
                    'checksum': s('pending'),
                },
            ),
        ],
        owner_token,
    )
    expect(st, 200, 'create backup Preparing', b)
    st, b = commit([update_write(bpath, {'status': s('Uploading')}, ['status'])], owner_token)
    expect(st, 200, 'backup Uploading', b)
    st, b = commit(
        [
            update_write(
                f'{bpath}/chunks/0',
                {'chunk_index': i(0), 'data': s('a' * 350001), 'byte_length': i(262144), 'checksum': s('abc')},
            ),
        ],
        owner_token,
    )
    expect(st, 403, 'reject oversized backup chunk', b)
    st, b = commit(
        [
            update_write(
                f'{bpath}/chunks/0',
                {'chunk_index': i(0), 'data': s('YWJj'), 'byte_length': i(3), 'checksum': s('abc')},
            ),
        ],
        owner_token,
    )
    expect(st, 200, 'upload valid chunk', b)
    st, b = commit([update_write(bpath, {'status': s('Failed')}, ['status'])], owner_token)
    expect(st, 200, 'mark backup Failed', b)
    st, b = commit([delete_write(f'{bpath}/chunks/0'), delete_write(bpath)], owner_token)
    expect(st, 200, 'delete failed backup and chunk', b)

    # 12. Weekly backup logical_week validation, immutability, and stale Preparing cleanup.
    wpath = f'{base}/backups/w1'
    weekly_base = {
        'backup_id': s('w1'),
        'backup_type': s('weekly'),
        'backup_format_version': i(1),
        'schema_version': i(1),
        'source_generation': s('gen-2'),
        'source_revision': i(10),
        'created_at': i(t0),
        'status': s('Preparing'),
        'chunk_count': i(0),
        'total_bytes': i(0),
        'checksum': s('pending'),
        'logical_week': s('2026-12-19'),
    }
    # Invalid calendar date rejected.
    st, b = commit(
        [update_write(f'{base}/backups/wbad1', {**weekly_base, 'backup_id': s('wbad1'), 'logical_week': s('2026-02-30')})],
        owner_token,
    )
    expect(st, 403, 'reject impossible logical_week date', b)
    # Non-weekly backup with logical_week rejected.
    st, b = commit(
        [update_write(f'{base}/backups/mbad1', {**weekly_base, 'backup_id': s('mbad1'), 'backup_type': s('manual')})],
        owner_token,
    )
    expect(st, 403, 'reject logical_week on manual backup', b)
    # Valid weekly backup lifecycle + immutability check.
    st, b = commit([update_write(wpath, weekly_base)], owner_token)
    expect(st, 200, 'create weekly backup with logical_week', b)
    st, b = commit([update_write(wpath, {'status': s('Uploading'), 'logical_week': s('2026-12-26')}, ['status', 'logical_week'])], owner_token)
    expect(st, 403, 'reject mutating logical_week on update', b)
    st, b = commit([update_write(wpath, {'status': s('Uploading')}, ['status'])], owner_token)
    expect(st, 200, 'weekly backup Uploading', b)
    st, b = commit([update_write(f'{wpath}/chunks/0', {'chunk_index': i(0), 'data': s('YWJj'), 'byte_length': i(3), 'checksum': s('abc')})], owner_token)
    expect(st, 200, 'weekly upload chunk', b)
    st, b = commit([update_write(wpath, {'status': s('Verifying'), 'chunk_count': i(1), 'total_bytes': i(3)}, ['status', 'chunk_count', 'total_bytes'])], owner_token)
    expect(st, 200, 'weekly backup Verifying', b)
    st, b = commit([update_write(wpath, {'status': s('Complete'), 'completed_at': i(t0)}, ['status', 'completed_at'])], owner_token)
    expect(st, 200, 'weekly backup Complete', b)
    st, b = commit([update_write(wpath, {'status': s('Deleting')}, ['status'])], owner_token)
    expect(st, 200, 'weekly backup Deleting', b)
    st, b = commit([delete_write(f'{wpath}/chunks/0'), delete_write(wpath)], owner_token)
    expect(st, 200, 'delete completed weekly backup and chunk', b)
    # Stale Preparing cannot go directly to Deleting; must go Preparing -> Failed -> delete.
    spath = f'{base}/backups/s1'
    st, b = commit([update_write(spath, {**weekly_base, 'backup_id': s('s1')})], owner_token)
    expect(st, 200, 'create stale Preparing backup', b)
    st, b = commit([update_write(spath, {'status': s('Deleting')}, ['status'])], owner_token)
    expect(st, 403, 'reject Preparing -> Deleting directly', b)
    st, b = commit([update_write(spath, {'status': s('Failed')}, ['status'])], owner_token)
    expect(st, 200, 'transition stale Preparing -> Failed', b)
    st, b = commit([delete_write(spath)], owner_token)
    expect(st, 200, 'delete stale Failed backup', b)

    print('PASS: TRSP v1 Auth + Firestore Emulator rules suite passed')


def main():
    if sys.argv[1:] == ['--child']:
        child()
        return
    if sys.argv[1:]:
        raise SystemExit('Unexpected arguments')
    with tempfile.TemporaryDirectory(prefix='thawabiti-trsp-emulator-') as temp:
        config = Path(temp) / 'firebase.json'
        config.write_text(
            json.dumps(
                {
                    'firestore': {'rules': str(ROOT / 'security/firestore_deny_baseline.rules')},
                    'emulators': {
                        'firestore': {'host': '127.0.0.1', 'port': 18080},
                        'auth': {'host': '127.0.0.1', 'port': 19099},
                        'ui': {'enabled': False},
                    },
                }
            )
        )
        command = f'{sys.executable} {Path(__file__).resolve()} --child'
        result = subprocess.run(
            ['firebase', 'emulators:exec', '--config', str(config), '--only', 'auth,firestore', '--project', PROJECT, command],
            cwd=temp,
        )
        raise SystemExit(result.returncode)


if __name__ == '__main__':
    main()
