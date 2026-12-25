import 'dart:convert';
import 'dart:io';

import 'package:app/core/database/local_database.dart';
import 'package:app/core/database/local_outbox.dart';
import 'package:app/core/time/mod_recurrence.dart';
import 'package:app/features/auth/services/device_init_service.dart';
import 'package:app/features/auth/services/owner_auth_service.dart';
import 'package:app/features/backup/models/mod_backup.dart';
import 'package:app/features/backup/repositories/firestore_backup_cloud_repository.dart';
import 'package:app/features/backup/services/backup_codec.dart';
import 'package:app/features/backup/services/backup_service.dart';
import 'package:app/features/backup/services/restore_service.dart';
import 'package:app/features/daily_constants/models/mod_constant_change.dart';
import 'package:app/features/daily_constants/models/mod_lifecycle_transition.dart';
import 'package:app/features/daily_constants/models/mod_measurement.dart';
import 'package:app/features/daily_constants/models/recording_request.dart';
import 'package:app/features/daily_constants/repositories/daily_constants_repository.dart';
import 'package:app/features/sync/models/mod_sync.dart';
import 'package:app/features/sync/repositories/firestore_cloud_repository.dart';
import 'package:app/features/sync/repositories/sync_store.dart';
import 'package:app/features/sync/services/sync_engine.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:drift/native.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/features/daily_constants/repositories/fixtures.dart';

final class _EmulatorAuthGateway implements AuthGateway {
  _EmulatorAuthGateway(this._auth);
  final FirebaseAuth _auth;
  @override
  Future<String> signIn() async => _auth.currentUser!.uid;
  @override
  Future<String?> refreshSessionUid() async => _auth.currentUser?.uid;
  @override
  Future<void> signOut() => _auth.signOut();
}

Future<void> _loadEmulatorRules(String ownerUid) async {
  final client = HttpClient();
  try {
    final req = await client.putUrl(
      Uri.parse(
        'http://127.0.0.1:18080/emulator/v1/projects/demo-thawabiti:securityRules',
      ),
    );
    req.headers.contentType = ContentType.json;
    const rulesPath = String.fromEnvironment('EMULATOR_RULES_B64');
    final template = utf8.decode(base64Decode(rulesPath));
    final rules = template.replaceAll(
      '__APPROVED_OWNER_UID__',
      jsonEncode(ownerUid),
    );
    req.write(
      jsonEncode({
        'rules': {
          'files': [
            {'name': 'firestore.rules', 'content': rules},
          ],
        },
      }),
    );
    final res = await req.close();
    expect(res.statusCode, 200);
    await res.drain<void>();
  } finally {
    client.close();
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('real cloud_firestore client against local Firebase Emulator', (
    tester,
  ) async {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: 'demo-api-key',
        appId: '1:1234567890:android:0000000000000001',
        messagingSenderId: '1234567890',
        projectId: 'demo-thawabiti',
      ),
    );
    final auth = FirebaseAuth.instance;
    final firestore = FirebaseFirestore.instance;
    await auth.useAuthEmulator(
      '127.0.0.1',
      19099,
      automaticHostMapping: false,
    );
    firestore.useFirestoreEmulator(
      '127.0.0.1',
      18080,
      automaticHostMapping: false,
    );
    firestore.settings = const Settings(
      persistenceEnabled: false,
      sslEnabled: false,
    );

    final ownerCred = await auth.createUserWithEmailAndPassword(
      email: 'owner@example.invalid',
      password: 'synthetic-password',
    );
    final ownerUid = ownerCred.user!.uid;
    final otherCred = await auth.createUserWithEmailAndPassword(
      email: 'other@example.invalid',
      password: 'synthetic-password',
    );
    final otherUid = otherCred.user!.uid;
    await _loadEmulatorRules(ownerUid);

    // 1. Unauthorized user denied by real rules + FirestoreCloudRepository.
    final otherCloud = FirestoreCloudRepository(
      firestore: firestore,
      ownerUid: ownerUid,
    );
    expect(otherUid, isNot(ownerUid));
    await expectLater(
      otherCloud.readSyncState(),
      throwsA(SyncFailure.permissionDenied),
    );

    // 2. Sign back in as owner and bootstrap active generation.
    await auth.signInWithEmailAndPassword(
      email: 'owner@example.invalid',
      password: 'synthetic-password',
    );
    final cloud = FirestoreCloudRepository(
      firestore: firestore,
      ownerUid: ownerUid,
    );
    final backupCloud = FirestoreBackupCloudRepository(
      firestore: firestore,
      ownerUid: ownerUid,
    );
    final initialState = await cloud.bootstrapSyncState(
      generation: 'gen-1',
      now: now,
    );
    expect(initialState.cloudRevision, 0);

    // 3. Push constant + criteria #1, verify idempotent retry, delete record twice,
    //    and cancel future criteria v2 through real Firestore rules.
    final db = await LocalDatabase.open(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = DailyConstantsRepository(db);
    await DeviceInitService(db).bindAndInitialize(
      approvedOwnerUid: ownerUid,
      generation: 'gen-1',
      initialRevision: 0,
      clock: TestClock(now),
    );
    await repo.insertConstant(fixture(), LocalOperation('op-create'));
    final store = SyncStore(db, repo);
    final engine = SyncEngine(
      auth: OwnerAuthService(_EmulatorAuthGateway(auth)),
      cloud: cloud,
      store: store,
      clock: TestClock(now),
    );
    final first = await engine.synchronize(approvedOwnerUid: ownerUid);
    expect(first.status, SyncCycleStatus.completed);
    expect(first.confirmed, 1);

    // Idempotent retry returns the original receipt without bumping revision.
    final retryReceipt = await cloud.applyMutation(
      mutation: CloudOperationPayload(
        operationId: 'op-create',
        deviceId: (await store.deviceId())!,
        entityType: 'daily_constants',
        entityKey: id,
        operationType: 'create',
        dataGeneration: 'gen-1',
        baseRevision: null,
        payload: const {},
        createdAt: now,
      ),
    );
    expect(retryReceipt.cloudRevision, 1);

    // Sequential UpdateDetails -> ScheduleCriteria + applyRecording (`fact`
    // payload shape) + cancel future criteria v2 through real TRSP v1 rules.
    await repo.applyChange(
      UpdateDetails('op-det-real', id, name: 'Real Sync Name'),
      TestClock(now),
    );
    await repo.applyChange(
      ScheduleCriteria(
        'op-sched-v2',
        id,
        const Criteria(Measurement.boolean(), Recurrence.daily()),
      ),
      TestClock(now),
    );
    await repo.applyRecording(
      RecordingRequest(
        operationId: 'op-rec-real',
        constantId: id,
        date: date,
        action: RecordingAction.setValue,
        value: 3,
        unit: 'صفحة',
      ),
      TestClock(now),
    );
    await repo.applyRecording(
      RecordingRequest(
        operationId: 'op-exc-real',
        constantId: id,
        date: date,
        action: RecordingAction.saveExcuse,
        reason: 'emulator test excuse',
      ),
      TestClock(now),
    );
    final realSync = await engine.synchronize(approvedOwnerUid: ownerUid);
    if (realSync.status != SyncCycleStatus.completed) {
      for (final o in await db.select(db.syncOutbox).get()) {
        debugPrint(
          'EMU_OUTBOX ${o.localSequence} ${o.entityType} ${o.operationType} '
          'base=${o.baseRevision} status=${o.status} err=${o.lastError} '
          'conflict=${o.conflictData}',
        );
      }
    }
    expect(realSync.status, SyncCycleStatus.completed);
    expect(realSync.conflicts, 0);
    expect(realSync.confirmed, 5);

    final dev = (await store.deviceId())!;
    final cancelReceipt = await cloud.applyMutation(
      mutation: CloudOperationPayload(
        operationId: 'op-cancel-v2',
        deviceId: dev,
        entityType: 'criteria_versions',
        entityKey: jsonEncode([id, 2]),
        operationType: 'cancel',
        dataGeneration: 'gen-1',
        baseRevision: null,
        payload: const {},
        createdAt: now,
      ),
    );
    expect(cancelReceipt.cloudRevision, 7);

    // Repeated same-day record delete -> re-record -> delete within 90 days.
    final rec = {
      'constant_id': id,
      'logical_date': date,
      'measurement_type': 'count',
      'actual_value': 2,
      'occurred_at': null,
      'violation_recorded': null,
      'abstinence_confirmed_at': null,
      'recorded_at': now,
      'updated_at': now,
    };
    for (final (op, action) in const [
      ('rec-put-1', 'put'),
      ('rec-del-1', 'removeRecord'),
      ('rec-put-2', 'put'),
      ('rec-del-2', 'removeRecord'),
    ]) {
      await cloud.applyMutation(
        mutation: CloudOperationPayload(
          operationId: op,
          deviceId: dev,
          entityType: 'daily_records',
          entityKey: jsonEncode([id, date]),
          operationType: action,
          dataGeneration: 'gen-1',
          baseRevision: null,
          payload: action == 'put' ? {'record': rec} : const {},
          createdAt: now,
        ),
      );
    }

    // 4. Backup + staged historical restore to gen-2 + generation isolation check.
    final snapshot = await BackupService.captureLocalSnapshot(
      db,
      sourceGeneration: 'gen-1',
      sourceRevision: 7,
      createdAt: now,
      requireCleanOutbox: false,
    );
    final backupService = BackupService(backupCloud);
    final backup = await backupService.createCloudBackup(
      type: BackupType.manual,
      snapshot: snapshot,
      appVersion: '1.30.133',
      storageUtilization: 0.1,
    );
    expect(backup.status, BackupStatus.complete);

    final restore = RestoreService(
      auth: OwnerAuthService(_EmulatorAuthGateway(auth)),
      cloud: cloud,
      backupCloud: backupCloud,
      backupService: backupService,
      codec: BackupCodec(),
    );
    final promoted = await restore.executeHistoricalCloudRestore(
      approvedOwnerUid: ownerUid,
      targetBackup: backup,
      currentConfirmedSnapshot: snapshot,
      stagingGeneration: 'gen-2',
      appVersion: '1.30.133',
      confirmed: true,
      nowUtcMs: now,
    );
    expect(promoted, 'gen-2');
    expect((await cloud.readSyncState())!.activeGeneration, 'gen-2');

    // Old-generation write rejected after promotion.
    await expectLater(
      cloud.applyMutation(
        mutation: CloudOperationPayload(
          operationId: 'stale-gen-1-op',
          deviceId: dev,
          entityType: 'daily_constants',
          entityKey: id,
          operationType: 'details',
          dataGeneration: 'gen-1',
          baseRevision: null,
          payload: const {
            'constant': {'name': 'stale'},
          },
          createdAt: now,
        ),
      ),
      throwsA(SyncFailure.generationMismatch),
    );

    // 5. Distributed deletion of archived constant in gen-2.
    await repo.changeLifecycle(
      operationId: 'arch-1',
      id: id,
      target: LifecycleState.archived,
      clock: TestClock(now),
    );
    final delTombstone = await cloud.commitConstantDeletion(
      generation: 'gen-2',
      operationId: 'del-const-1',
      deviceId: dev,
      constantId: id,
      deletedAt: now,
    );
    expect(delTombstone.entityType, 'daily_constants');
    expect(
      await cloud.cleanupTombstonedDescendants(
        generation: 'gen-2',
        constantId: id,
        limit: 100,
      ),
      greaterThanOrEqualTo(1),
    );

    // 6. Measure real production Argon2id timing on this device (timing only).
    final sw = Stopwatch()..start();
    await BackupCodec().encryptExternalExport(
      snapshot: snapshot,
      passphrase: 'synthetic-benchmark-passphrase',
      kdfParams: const Argon2Params.production(),
    );
    sw.stop();
    debugPrint('ARGON2ID_PROD_MS=${sw.elapsedMilliseconds}');
  });
}
