import 'dart:convert';
import 'dart:io';

import 'package:app/core/database/local_database.dart';
import 'package:app/core/time/logical_calendar.dart';
import 'package:app/core/time/mod_recurrence.dart';
import 'package:app/features/auth/services/device_init_service.dart';
import 'package:app/features/auth/services/device_onboarding_service.dart';
import 'package:app/features/auth/services/owner_auth_service.dart';
import 'package:app/features/daily_constants/models/mod_constant_change.dart';
import 'package:app/features/daily_constants/models/mod_lifecycle_transition.dart';
import 'package:app/features/daily_constants/models/mod_measurement.dart';
import 'package:app/features/daily_constants/models/recording_request.dart';
import 'package:app/features/daily_constants/repositories/daily_constants_repository.dart';
import 'package:app/features/sync/models/mod_sync.dart';
import 'package:app/features/sync/repositories/cloud_repository.dart';
import 'package:app/features/sync/repositories/firestore_cloud_repository.dart';
import 'package:app/features/sync/repositories/sync_store.dart';
import 'package:app/features/sync/services/sync_engine.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../daily_constants/repositories/fixtures.dart';

final class _StaticAuthGateway implements AuthGateway {
  _StaticAuthGateway(this._uid);
  final String _uid;
  @override
  Future<String> signIn() async => _uid;
  @override
  Future<String?> refreshSessionUid() async => _uid;
  @override
  Future<void> signOut() async {}
}

/// Firestore Emulator REST client implementing the exact TRSP v1 mapping and
/// two-step `daily_constants` `cancel` contract used by `FirestoreCloudRepository`.
/// Strictly validates every write against `security/firestore_trsp_v1.rules.template`.
final class _EmulatorCloudRepository implements CloudRepository {
  _EmulatorCloudRepository({
    required this._projectId,
    required this._ownerUid,
    required this._idToken,
  });

  final String _projectId;
  final String _ownerUid;
  final String _idToken;
  static const _emulatorHost = '127.0.0.1';
  static const _emulatorPort = 18080;

  String get _docRoot => 'projects/$_projectId/databases/(default)/documents';
  String get _baseUrl => 'http://$_emulatorHost:$_emulatorPort/v1/$_docRoot';
  String get _statePath => 'owners/$_ownerUid/sync_state/current';
  String _genPath(String g, String c) => 'owners/$_ownerUid/generations/$g/$c';

  Future<(int, Map<String, Object?>?)> _req(
    String method,
    String pathAndQuery, [
    Map<String, Object?>? body,
  ]) async {
    final client = HttpClient();
    try {
      final uri = Uri.parse('$_baseUrl$pathAndQuery');
      final req = await client.openUrl(method, uri);
      req.headers.set('Authorization', 'Bearer $_idToken');
      req.headers.contentType = ContentType.json;
      if (body != null) req.write(jsonEncode(body));
      final res = await req.close();
      final raw = await utf8.decodeStream(res);
      if (raw.isEmpty) return (res.statusCode, null);
      final decoded = jsonDecode(raw);
      return (res.statusCode, decoded is Map<String, Object?> ? decoded : null);
    } finally {
      client.close();
    }
  }

  static Map<String, Object?> _encodeValue(Object? v) {
    if (v == null) return {'nullValue': null};
    if (v is bool) return {'booleanValue': v};
    if (v is int) return {'integerValue': '$v'};
    if (v is double) return {'doubleValue': v};
    if (v is String) return {'stringValue': v};
    if (v is List) {
      return {
        'arrayValue': {'values': [for (final item in v) _encodeValue(item)]},
      };
    }
    if (v is Map) {
      return {'mapValue': {'fields': _encodeFields(v.cast<String, Object?>())}};
    }
    throw ArgumentError('Unsupported Firestore value: $v');
  }

  static Map<String, Object?> _encodeFields(Map<String, Object?> data) => {
    for (final e in data.entries) e.key: _encodeValue(e.value),
  };

  static Object? _decodeValue(Map<String, Object?> v) {
    if (v.containsKey('nullValue')) return null;
    if (v.containsKey('booleanValue')) return v['booleanValue'];
    if (v.containsKey('integerValue')) return int.parse('${v['integerValue']}');
    if (v.containsKey('doubleValue')) return (v['doubleValue'] as num).toDouble();
    if (v.containsKey('stringValue')) return v['stringValue'];
    if (v.containsKey('timestampValue')) {
      return DateTime.parse('${v['timestampValue']}').millisecondsSinceEpoch;
    }
    if (v.containsKey('mapValue')) {
      final f = ((v['mapValue'] as Map)['fields'] as Map?)?.cast<String, Object?>() ?? const {};
      return _decodeFields(f);
    }
    if (v.containsKey('arrayValue')) {
      final vals = ((v['arrayValue'] as Map)['values'] as List?) ?? const [];
      return [for (final item in vals) _decodeValue((item as Map).cast<String, Object?>())];
    }
    return null;
  }

  static Map<String, Object?> _decodeFields(Map<String, Object?> fields) => {
    for (final e in fields.entries)
      e.key: _decodeValue((e.value as Map).cast<String, Object?>()),
  };

  Future<Map<String, Object?>?> _getDoc(String relPath) async {
    final (code, body) = await _req('GET', '/$relPath');
    if (code == 404) return null;
    if (code != 200) throw SyncFailure.permissionDenied;
    final fields = (body?['fields'] as Map?)?.cast<String, Object?>();
    return fields == null ? null : _decodeFields(fields);
  }

  Future<List<Map<String, Object?>>> _listCollection(String relPath) async {
    final (code, body) = await _req('GET', '/$relPath?pageSize=200');
    if (code == 404) return const [];
    if (code != 200) throw SyncFailure.permissionDenied;
    final docs = (body?['documents'] as List?) ?? const [];
    return [
      for (final d in docs)
        _decodeFields(((d as Map)['fields'] as Map).cast<String, Object?>()),
    ];
  }

  Future<void> _commit(List<Map<String, Object?>> writes) async {
    final (code, body) = await _req('POST', ':commit', {'writes': writes});
    if (code != 200) {
      throw StateError('Firestore emulator commit failed ($code): $body');
    }
  }

  Map<String, Object?> _updateWrite(String relPath, Map<String, Object?> data, [List<String>? mask]) => {
    'update': {
      'name': '$_docRoot/$relPath',
      'fields': _encodeFields(data),
    },
    if (mask != null) 'updateMask': {'fieldPaths': mask},
  };

  Map<String, Object?> _deleteWrite(String relPath) => {
    'delete': '$_docRoot/$relPath',
  };

  static SyncStateSnapshot _parseState(Map<String, Object?> data) => SyncStateSnapshot(
    activeGeneration: data['active_generation'] as String,
    stagingGeneration: data['staging_generation'] as String?,
    cloudRevision: (data['cloud_revision'] as num).toInt(),
    minAvailableRevision: (data['min_available_revision'] as num).toInt(),
    cloudSchemaVersion: (data['cloud_schema_version'] as num).toInt(),
    syncProtocolVersion: (data['sync_protocol_version'] as num).toInt(),
    maintenanceState: MaintenanceState.fromDb(data['maintenance_state'] as String),
    updatedAt: (data['updated_at'] as num).toInt(),
  );

  static CloudOperationReceipt _parseReceipt(Map<String, Object?> data, String localKey) =>
      CloudOperationReceipt(
        operationId: data['operation_id'] as String,
        dataGeneration: data['data_generation'] as String,
        cloudRevision: (data['cloud_revision'] as num).toInt(),
        entityType: data['entity_type'] as String,
        entityKey: localKey,
        deviceId: data['device_id'] as String,
        operationType: data['operation_type'] as String,
        createdAt: (data['created_at'] as num).toInt(),
      );

  @override
  Future<SyncStateSnapshot?> readSyncState() async {
    final d = await _getDoc(_statePath);
    return d == null ? null : _parseState(d);
  }

  @override
  Future<SyncStateSnapshot> bootstrapSyncState({required String generation, required int now}) async {
    final data = <String, Object?>{
      'active_generation': generation,
      'staging_generation': null,
      'cloud_revision': 0,
      'min_available_revision': 0,
      'cloud_schema_version': cloudSchemaVersion,
      'sync_protocol_version': syncProtocolVersion,
      'maintenance_state': MaintenanceState.idle.dbValue,
      'updated_at': now,
    };
    await _commit([_updateWrite(_statePath, data)]);
    return _parseState(data);
  }

  @override
  Future<CloudOperationReceipt?> readOperationReceipt({
    required String generation,
    required String operationId,
  }) async {
    final d = await _getDoc('${_genPath(generation, 'sync_operations')}/$operationId');
    if (d == null) return null;
    return _parseReceipt(
      d,
      localEntityKeyFromFirestore(d['entity_type'] as String, d['entity_key'] as String),
    );
  }

  @override
  Future<List<CloudChange>> pullChanges({
    required String generation,
    required int afterRevision,
    required int limit,
  }) async {
    final ops = (await _listCollection(_genPath(generation, 'sync_operations')))
        .where((o) => (o['cloud_revision'] as num).toInt() > afterRevision)
        .toList()
      ..sort((a, b) => (a['cloud_revision'] as num).compareTo(b['cloud_revision'] as num));
    final page = ops.take(limit);
    final results = <CloudChange>[];
    for (final op in page) {
      final entityType = op['entity_type'] as String;
      final rawKey = op['entity_key'] as String;
      final opType = op['operation_type'] as String;
      final rev = (op['cloud_revision'] as num).toInt();
      final opId = op['operation_id'] as String;
      final docId = canonicalFirestoreDocId(entityType, rawKey);
      final localKey = localEntityKeyFromFirestore(entityType, rawKey);
      if (opType == 'delete' || (entityType == 'criteria_versions' && opType == 'cancel')) {
        final tId = canonicalTombstoneDocId(
          entityType: entityType,
          entityKey: docId,
          deletionRevision: rev,
        );
        final t = await _getDoc('${_genPath(generation, 'tombstones')}/$tId');
        results.add(CloudChange(
          revision: rev,
          entityType: entityType,
          entityKey: localKey,
          operationId: opId,
          operationType: opType,
          tombstone: t == null
              ? null
              : CloudTombstone(
                  entityType: t['entity_type'] as String,
                  entityKey: t['entity_key'] as String,
                  deletionRevision: (t['deletion_revision'] as num).toInt(),
                  operationId: t['operation_id'] as String,
                  deletedAt: (t['deleted_at'] as num).toInt(),
                  dataGeneration: t['data_generation'] as String,
                ),
        ));
        continue;
      }
      final payload = await _getDoc('${_genPath(generation, firestoreCollectionFor(entityType))}/$docId');
      Map<String, Object?>? structured;
      if (payload != null) {
        if (entityType == 'daily_constants') {
          structured = {'constant': payload};
          if (const {'create', 'insert', 'initial', 'schedule', 'editFuture', 'update'}.contains(opType)) {
            final allCriteria = await _listCollection(_genPath(generation, 'criteria_versions'));
            final matching = allCriteria.where((c) => c['constant_id'] == docId).toList();
            if (matching.isNotEmpty) structured['criteriaList'] = matching;
          }
        } else {
          structured = switch (entityType) {
            'daily_records' => {'record': payload},
            'daily_excuses' => {'excuse': payload},
            'lifecycle_transitions' => {'transition': payload},
            _ => payload,
          };
        }
      }
      results.add(CloudChange(
        revision: rev,
        entityType: entityType,
        entityKey: localKey,
        operationId: opId,
        operationType: opType,
        data: structured,
      ));
    }
    return results;
  }

  @override
  Future<CloudOperationReceipt> applyMutation({required CloudOperationPayload mutation}) async {
    final g = mutation.dataGeneration;
    final opPath = '${_genPath(g, 'sync_operations')}/${mutation.operationId}';
    final existing = await _getDoc(opPath);
    if (existing != null) return _parseReceipt(existing, mutation.entityKey);

    final docId = canonicalFirestoreDocId(mutation.entityType, mutation.entityKey);
    final entityPath = '${_genPath(g, firestoreCollectionFor(mutation.entityType))}/$docId';

    final removedVersion =
        mutation.entityType == 'daily_constants' && mutation.operationType == 'cancel'
            ? mutation.payload['removedVersion']
            : null;
    if (removedVersion is int && removedVersion > 1) {
      final cvOpId = '${mutation.operationId}__cv';
      final cvOpPath = '${_genPath(g, 'sync_operations')}/$cvOpId';
      final cvDocId = '${docId}__$removedVersion';
      final cvPath = '${_genPath(g, 'criteria_versions')}/$cvDocId';
      final cvOpExisting = await _getDoc(cvOpPath);
      final cvExisting = await _getDoc(cvPath);
      if (cvOpExisting == null && cvExisting != null) {
        final state = await readSyncState();
        final parent = await _getDoc(entityPath);
        if (mutation.baseRevision != null &&
            parent != null &&
            (parent['entity_revision'] as num).toInt() > mutation.baseRevision!) {
          throw SyncFailure.conflict;
        }
        final cvNextRev = state!.cloudRevision + 1;
        final tId = canonicalTombstoneDocId(
          entityType: 'criteria_versions',
          entityKey: cvDocId,
          deletionRevision: cvNextRev,
        );
        await _commit([
          _updateWrite('${_genPath(g, 'tombstones')}/$tId', {
            'entity_type': 'criteria_versions',
            'entity_key': cvDocId,
            'deletion_revision': cvNextRev,
            'operation_id': cvOpId,
            'deleted_at': mutation.createdAt,
            'data_generation': g,
          }),
          _deleteWrite(cvPath),
          _updateWrite(cvOpPath, {
            'operation_id': cvOpId,
            'device_id': mutation.deviceId,
            'entity_type': 'criteria_versions',
            'entity_key': cvDocId,
            'operation_type': 'cancel',
            'data_generation': g,
            'cloud_revision': cvNextRev,
            'created_at': mutation.createdAt,
          }),
          _updateWrite(_statePath, {
            'cloud_revision': cvNextRev,
            'updated_at': mutation.createdAt,
          }, ['cloud_revision', 'updated_at']),
        ]);
      }
    }

    final state = await readSyncState();
    final currentEntity = await _getDoc(entityPath);
    if (mutation.baseRevision != null && currentEntity != null) {
      final remoteRev = (currentEntity['entity_revision'] as num?)?.toInt() ?? 0;
      if (remoteRev > mutation.baseRevision!) throw SyncFailure.conflict;
    }
    final nextRev = state!.cloudRevision + 1;
    final body = extractFirestoreEntityBody(
      mutation.entityType,
      mutation.payload,
      mutation.operationId,
      nextRev,
    );
    final writes = <Map<String, Object?>>[_updateWrite(entityPath, body)];
    if (mutation.entityType == 'daily_constants') {
      final criteria = mutation.payload['criteria'];
      if (criteria is Map<String, Object?>) {
        final cid = criteria['constant_id'] as String;
        final vNo = criteria['version_no'];
        writes.add(_updateWrite('${_genPath(g, 'criteria_versions')}/${cid}__$vNo', {
          ...criteria,
          'last_operation_id': mutation.operationId,
          'entity_revision': nextRev,
        }));
      }
    }
    final receiptData = <String, Object?>{
      'operation_id': mutation.operationId,
      'device_id': mutation.deviceId,
      'entity_type': mutation.entityType,
      'entity_key': docId,
      'operation_type': mutation.operationType,
      'data_generation': g,
      'cloud_revision': nextRev,
      'created_at': mutation.createdAt,
      if (mutation.baseRevision != null) 'base_revision': mutation.baseRevision,
    };
    writes.add(_updateWrite(opPath, receiptData));
    writes.add(_updateWrite(_statePath, {
      'cloud_revision': nextRev,
      'updated_at': mutation.createdAt,
    }, ['cloud_revision', 'updated_at']));
    await _commit(writes);
    return _parseReceipt(receiptData, mutation.entityKey);
  }

  @override
  Future<int> verifyServerTime() async {
    await _commit([
      {
        'transform': {
          'document': '$_docRoot/owners/$_ownerUid/clock_probe/current',
          'fieldTransforms': [
            {'fieldPath': 'server_time', 'setToServerValue': 'REQUEST_TIME'},
          ],
        },
      },
    ]);
    final d = await _getDoc('owners/$_ownerUid/clock_probe/current');
    return (d!['server_time'] as num).toInt();
  }

  @override
  Future<CloudTombstone?> readTombstone({required String generation, required String entityType, required String entityKey}) async => null;
  @override
  Future<CloudTombstone> commitConstantDeletion({required String generation, required String operationId, required String deviceId, required String constantId, required int deletedAt}) => throw UnimplementedError();
  @override
  Future<int> cleanupTombstonedDescendants({required String generation, required String constantId, required int limit}) async => 0;
  @override
  Future<int> cleanupExpiredOperations({required String generation, required int beforeRevision, required int limit}) async => 0;
}

Future<({String uid, String idToken})> _signUpEmulator(String email) async {
  final client = HttpClient();
  try {
    final req = await client.postUrl(
      Uri.parse('http://127.0.0.1:19099/identitytoolkit.googleapis.com/v1/accounts:signUp?key=demo-key'),
    );
    req.headers.contentType = ContentType.json;
    req.write(jsonEncode({'email': email, 'password': 'synthetic-password', 'returnSecureToken': true}));
    final res = await req.close();
    final body = jsonDecode(await utf8.decodeStream(res)) as Map<String, Object?>;
    expect(res.statusCode, 200);
    return (uid: body['localId'] as String, idToken: body['idToken'] as String);
  } finally {
    client.close();
  }
}

Future<void> _loadTrspRules(String ownerUid) async {
  final client = HttpClient();
  try {
    final template = File('../security/firestore_trsp_v1.rules.template').readAsStringSync();
    final rules = template.replaceAll('__APPROVED_OWNER_UID__', jsonEncode(ownerUid));
    final req = await client.putUrl(
      Uri.parse('http://127.0.0.1:18080/emulator/v1/projects/demo-thawabiti:securityRules'),
    );
    req.headers.contentType = ContentType.json;
    req.write(jsonEncode({'rules': {'files': [{'name': 'firestore.rules', 'content': rules}]}}));
    final res = await req.close();
    expect(res.statusCode, 200);
    await res.drain<void>();
  } finally {
    client.close();
  }
}

void main() {
  final runEmulator = const bool.fromEnvironment('THAWABITI_FIRESTORE_EMU');
  test(
    'multi-device TRSP v1 criteria sync, cancel v3, historical v1/v2 preservation, and new device restore',
    () async {
      final owner = await _signUpEmulator('multidevice-owner@example.invalid');
      await _loadTrspRules(owner.uid);
      final cloud = _EmulatorCloudRepository(
        projectId: 'demo-thawabiti',
        ownerUid: owner.uid,
        idToken: owner.idToken,
      );
      final auth = OwnerAuthService(_StaticAuthGateway(owner.uid));

      final tmp = Directory.systemTemp.createTempSync('thawabiti-multidev-');
      addTearDown(() => tmp.deleteSync(recursive: true));

      final day1 = '2026-12-19';
      final day2 = '2026-12-20';
      final t1 = LogicalCalendar.dayStart(day1) + 3600000;
      final t2 = LogicalCalendar.dayStart(day2) + 3600000;
      final clockA = TestClock(t1);
      final clockB = TestClock(t1);
      final clockC = TestClock(t2);

      Future<({LocalDatabase db, DailyConstantsRepository repo, SyncStore store, SyncEngine engine})> openDevice(String name, TestClock clock) async {
        final db = await LocalDatabase.open(NativeDatabase(File('${tmp.path}/$name.sqlite')));
        addTearDown(db.close);
        final repo = DailyConstantsRepository(db);
        final store = SyncStore(db, repo);
        final engine = SyncEngine(auth: auth, cloud: cloud, store: store, clock: clock);
        return (db: db, repo: repo, store: store, engine: engine);
      }

      final devA = await openDevice('deviceA', clockA);
      final devB = await openDevice('deviceB', clockB);
      final devC = await openDevice('deviceC', clockC);

      // 1. Onboard Device A (empty cloud -> bootstrap) and Device B (joins same gen).
      expect(await DeviceOnboardingService(auth: auth, cloud: cloud, init: DeviceInitService(devA.db), clock: clockA, syncEngine: devA.engine, targetDb: devA.db).signInAndInitialize(approvedOwnerUid: owner.uid), OnboardingOutcome.ready);
      expect(await DeviceOnboardingService(auth: auth, cloud: cloud, init: DeviceInitService(devB.db), clock: clockB, syncEngine: devB.engine, targetDb: devB.db).signInAndInitialize(approvedOwnerUid: owner.uid), OnboardingOutcome.ready);

      // 2. Create constant with v1 on Device A -> sync -> pull onto Device B WITH v1.
      final createReq = CreateConstant(
        'op-a-create',
        'ثابت تعدد الأجهزة',
        Criteria(Measurement.count(NumericComparison.atLeast, 2, unit: 'times'), const Recurrence.daily()),
        start: const Start.today(),
      );
      final createPreview = await devA.repo.preview(createReq, clockA);
      final created = await devA.repo.applyChange(createReq, clockA, confirmed: createPreview);
      final cid = created.id;
      final syncA1 = await devA.engine.synchronize(approvedOwnerUid: owner.uid);
      expect(syncA1.status, SyncCycleStatus.completed);
      expect(syncA1.conflicts, 0);

      final syncB1 = await devB.engine.synchronize(approvedOwnerUid: owner.uid);
      expect(syncB1.status, SyncCycleStatus.completed);
      expect(syncB1.conflicts, 0);
      final bV1 = await devB.repo.constant(cid);
      expect(bV1, isNotNull);
      expect(bV1!.lastVersionNo, 1);
      expect(bV1.criteriaVersions.map((v) => v.versionNo), [1]);
      expect(bV1.criteriaVersions.single.measurement.targetValue, 2);

      // 3. Schedule v2 on Device A (effective day2) -> sync -> pull onto Device B WITH v2.
      final v2Req = ScheduleCriteria(
        'op-a-v2',
        cid,
        Criteria(Measurement.count(NumericComparison.atLeast, 4, unit: 'times'), const Recurrence.daily()),
      );
      await devA.repo.applyChange(v2Req, clockA, confirmed: await devA.repo.preview(v2Req, clockA));
      expect((await devA.engine.synchronize(approvedOwnerUid: owner.uid)).status, SyncCycleStatus.completed);
      expect((await devB.engine.synchronize(approvedOwnerUid: owner.uid)).status, SyncCycleStatus.completed);
      final bV2 = await devB.repo.constant(cid);
      expect(bV2!.lastVersionNo, 2);
      expect(bV2.criteriaVersions.map((v) => v.versionNo), [1, 2]);
      expect(bV2.criteriaVersions.last.measurement.targetValue, 4);

      // 4. Record daily value + excuse on Device B -> sync -> pull onto Device A.
      await devB.repo.applyRecording(
        RecordingRequest(operationId: 'op-b-rec', constantId: cid, date: day1, action: RecordingAction.setValue, value: 2, unit: 'times', confirmAfterActivation: true),
        clockB,
      );
      await devB.repo.applyRecording(
        RecordingRequest(operationId: 'op-b-exc', constantId: cid, date: day1, action: RecordingAction.saveExcuse, reason: 'multi-device excuse'),
        clockB,
      );
      expect((await devB.engine.synchronize(approvedOwnerUid: owner.uid)).status, SyncCycleStatus.completed);
      expect((await devA.engine.synchronize(approvedOwnerUid: owner.uid)).status, SyncCycleStatus.completed);

      // 5. Advance clocks to day2 (v1 is historical, v2 is active). Schedule future v3 then cancel v3!
      clockA.instant = t2;
      clockB.instant = t2;
      final v3Req = ScheduleCriteria(
        'op-a-v3',
        cid,
        Criteria(Measurement.count(NumericComparison.atLeast, 6, unit: 'times'), const Recurrence.daily()),
      );
      await devA.repo.applyChange(v3Req, clockA, confirmed: await devA.repo.preview(v3Req, clockA));
      expect((await devA.engine.synchronize(approvedOwnerUid: owner.uid)).status, SyncCycleStatus.completed);
      expect((await devB.engine.synchronize(approvedOwnerUid: owner.uid)).status, SyncCycleStatus.completed);
      expect((await devB.repo.constant(cid))!.criteriaVersions.map((v) => v.versionNo), [1, 2, 3]);

      final cancelReq = CancelCriteria('op-a-cancel-v3', cid, 3);
      await devA.repo.applyChange(cancelReq, clockA, confirmed: await devA.repo.preview(cancelReq, clockA));
      await devA.repo.changeLifecycle(operationId: 'op-a-pause', id: cid, target: LifecycleState.paused, clock: clockA);
      final syncACancel = await devA.engine.synchronize(approvedOwnerUid: owner.uid);
      expect(syncACancel.status, SyncCycleStatus.completed);
      expect(syncACancel.conflicts, 0);

      final syncBCancel = await devB.engine.synchronize(approvedOwnerUid: owner.uid);
      expect(syncBCancel.status, SyncCycleStatus.completed);
      expect(syncBCancel.conflicts, 0);

      // 6. Initialize brand-new Device C (empty SQLite) -> restores ALL facts cleanly!
      final initC = await DeviceOnboardingService(
        auth: auth,
        cloud: cloud,
        init: DeviceInitService(devC.db),
        clock: clockC,
        syncEngine: devC.engine,
        targetDb: devC.db,
      ).signInAndInitialize(approvedOwnerUid: owner.uid);
      expect(initC, OnboardingOutcome.ready);

      // 7. Verify strict consistency across Devices A, B, and C + Firestore!
      for (final (label, d) in [('A', devA), ('B', devB), ('C', devC)]) {
        expect(await d.store.outboxOrdered(), isEmpty, reason: 'Device $label outbox not empty');
        final c = await d.repo.constant(cid);
        expect(c, isNotNull, reason: 'Device $label missing constant');
        expect(c!.lastVersionNo, 3, reason: 'Device $label last_version_no mismatch');
        expect(c.criteriaVersions.map((v) => v.versionNo), [1, 2], reason: 'Device $label criteria mismatch');
        expect(c.criteriaVersions[0].measurement.targetValue, 2, reason: 'Device $label historical v1 changed');
        expect(c.criteriaVersions[1].measurement.targetValue, 4, reason: 'Device $label active v2 changed');
        final recs = await d.db.select(d.db.dailyRecords).get();
        expect(recs.single.actualValue, 2, reason: 'Device $label record missing');
        final excs = await d.db.select(d.db.dailyExcuses).get();
        expect(excs.single.reason, 'multi-device excuse', reason: 'Device $label excuse missing');
        final trs = await d.db.select(d.db.lifecycleTransitions).get();
        expect(trs.single.targetState, 'paused', reason: 'Device $label lifecycle transition missing');
      }
      final state = await cloud.readSyncState();
      final cloudCriteria = await cloud._listCollection(cloud._genPath(state!.activeGeneration, 'criteria_versions'));
      expect(cloudCriteria.map((c) => c['version_no']).toList()..sort(), [1, 2]);
      final cloudTombstones = await cloud._listCollection(cloud._genPath(state.activeGeneration, 'tombstones'));
      expect(cloudTombstones.where((t) => t['entity_type'] == 'criteria_versions' && t['entity_key'] == '${cid}__3'), hasLength(1));
    },
    skip: !runEmulator ? 'Run via firebase emulators:exec with --dart-define=THAWABITI_FIRESTORE_EMU=true' : false,
  );
}
