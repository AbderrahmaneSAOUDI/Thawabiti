import 'dart:convert';

import 'package:app/core/database/local_database.dart';
import 'package:app/core/database/local_outbox.dart';
import 'package:app/core/time/logical_calendar.dart';
import 'package:app/features/auth/services/device_init_service.dart';
import 'package:app/features/auth/services/owner_auth_service.dart';
import 'package:app/features/daily_constants/models/mod_lifecycle_transition.dart';
import 'package:app/features/daily_constants/repositories/daily_constants_repository.dart';
import 'package:app/features/sync/models/mod_sync.dart';
import 'package:app/features/sync/repositories/cloud_repository.dart';
import 'package:app/features/sync/repositories/sync_store.dart';
import 'package:app/features/sync/services/sync_engine.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth/owner_auth_service_test.dart';
import '../daily_constants/repositories/fixtures.dart';

final class FakeCloudRepository implements CloudRepository {
  FakeCloudRepository({SyncStateSnapshot? initial, required this.serverTime})
    : state = initial;

  SyncStateSnapshot? state;
  int serverTime;
  final List<CloudChange> changes = [];
  final Map<String, CloudOperationReceipt> receipts = {};
  final Map<String, CloudTombstone> tombstones = {};
  int descendantsRemaining = 0;
  SyncFailure? failNextMutation;
  SyncFailure? failReadState;
  SyncFailure? failCommitDeletion;
  SyncFailure? failNextCleanup;
  bool failPull = false;
  bool conflictOnDifferentTotal = false;

  @override
  Future<SyncStateSnapshot?> readSyncState() async {
    if (failReadState != null) {
      final error = failReadState!;
      failReadState = null;
      throw error;
    }
    return state;
  }

  @override
  Future<SyncStateSnapshot> bootstrapSyncState({
    required String generation,
    required int now,
  }) async {
    state = SyncStateSnapshot(
      activeGeneration: generation,
      cloudRevision: 0,
      minAvailableRevision: 0,
      cloudSchemaVersion: cloudSchemaVersion,
      syncProtocolVersion: syncProtocolVersion,
      maintenanceState: MaintenanceState.idle,
      updatedAt: now,
    );
    return state!;
  }

  @override
  Future<List<CloudChange>> pullChanges({
    required String generation,
    required int afterRevision,
    required int limit,
  }) async {
    if (failPull) throw SyncFailure.networkUnavailable;
    return changes
        .where((change) => change.revision > afterRevision)
        .take(limit)
        .toList();
  }

  @override
  Future<CloudOperationReceipt?> readOperationReceipt({
    required String generation,
    required String operationId,
  }) async => receipts[operationId];

  @override
  Future<CloudOperationReceipt> applyMutation({
    required CloudOperationPayload mutation,
  }) async {
    final existing = receipts[mutation.operationId];
    if (existing != null) return existing;
    if (failNextMutation != null) {
      final error = failNextMutation!;
      failNextMutation = null;
      throw error;
    }
    if (tombstones.containsKey('daily_constants:${mutation.entityKey}')) {
      throw SyncFailure.conflict;
    }
    if (conflictOnDifferentTotal && mutation.entityType == 'daily_records') {
      throw SyncFailure.conflict;
    }
    final nextRev = state!.cloudRevision + 1;
    state = SyncStateSnapshot(
      activeGeneration: state!.activeGeneration,
      stagingGeneration: state!.stagingGeneration,
      cloudRevision: nextRev,
      minAvailableRevision: state!.minAvailableRevision,
      cloudSchemaVersion: state!.cloudSchemaVersion,
      syncProtocolVersion: state!.syncProtocolVersion,
      maintenanceState: state!.maintenanceState,
      updatedAt: mutation.createdAt,
    );
    final receipt = CloudOperationReceipt(
      operationId: mutation.operationId,
      dataGeneration: mutation.dataGeneration,
      cloudRevision: nextRev,
      entityType: mutation.entityType,
      entityKey: mutation.entityKey,
      deviceId: mutation.deviceId,
      operationType: mutation.operationType,
      createdAt: mutation.createdAt,
    );
    receipts[mutation.operationId] = receipt;
    changes.add(
      CloudChange(
        revision: nextRev,
        entityType: mutation.entityType,
        entityKey: mutation.entityKey,
        operationId: mutation.operationId,
        operationType: mutation.operationType,
        data: mutation.payload,
      ),
    );
    return receipt;
  }

  @override
  Future<CloudTombstone?> readTombstone({
    required String generation,
    required String entityType,
    required String entityKey,
  }) async => tombstones['$entityType:$entityKey'];

  @override
  Future<CloudTombstone> commitConstantDeletion({
    required String generation,
    required String operationId,
    required String deviceId,
    required String constantId,
    required int deletedAt,
  }) async {
    if (failCommitDeletion != null) {
      final error = failCommitDeletion!;
      failCommitDeletion = null;
      throw error;
    }
    final nextRev = state!.cloudRevision + 1;
    state = SyncStateSnapshot(
      activeGeneration: state!.activeGeneration,
      cloudRevision: nextRev,
      minAvailableRevision: state!.minAvailableRevision,
      cloudSchemaVersion: cloudSchemaVersion,
      syncProtocolVersion: syncProtocolVersion,
      maintenanceState: MaintenanceState.idle,
      updatedAt: deletedAt,
    );
    final tombstone = CloudTombstone(
      entityType: 'daily_constants',
      entityKey: constantId,
      deletionRevision: nextRev,
      operationId: operationId,
      deletedAt: deletedAt,
      dataGeneration: generation,
    );
    tombstones['daily_constants:$constantId'] = tombstone;
    changes.add(
      CloudChange(
        revision: nextRev,
        entityType: 'daily_constants',
        entityKey: constantId,
        operationId: operationId,
        operationType: 'delete',
        tombstone: tombstone,
      ),
    );
    return tombstone;
  }

  @override
  Future<int> cleanupTombstonedDescendants({
    required String generation,
    required String constantId,
    required int limit,
  }) async {
    if (failNextCleanup != null) {
      final error = failNextCleanup!;
      failNextCleanup = null;
      throw error;
    }
    final removed = descendantsRemaining > limit ? limit : descendantsRemaining;
    descendantsRemaining -= removed;
    return removed;
  }

  @override
  Future<int> cleanupExpiredOperations({
    required String generation,
    required int beforeRevision,
    required int limit,
  }) async => 0;

  @override
  Future<int> verifyServerTime() async => serverTime;
}

void main() {
  test('retry backoff follows approved capped schedule', () {
    const backoff = RetryBackoff();
    expect(backoff.delayForAttempt(1), const Duration(seconds: 5));
    expect(backoff.delayForAttempt(2), const Duration(seconds: 15));
    expect(backoff.delayForAttempt(3), const Duration(seconds: 30));
    expect(backoff.delayForAttempt(4), const Duration(minutes: 1));
    expect(backoff.delayForAttempt(5), const Duration(minutes: 2));
    expect(backoff.delayForAttempt(6), const Duration(minutes: 15));
    expect(backoff.delayForAttempt(12), const Duration(minutes: 15));
  });

  test(
    'pushes, recovers Sending op, and handles offline/quota safely',
    () async {
      final db = await LocalDatabase.open(NativeDatabase.memory());
      final repo = DailyConstantsRepository(db);
      await DeviceInitService(db).bindAndInitialize(
        approvedOwnerUid: 'synthetic-owner',
        generation: 'gen-1',
        initialRevision: 0,
        clock: TestClock(now),
      );
      await repo.insertConstant(fixture(), LocalOperation('create-1'));
      final gateway = FakeGateway()..networkUnavailable = true;
      final cloud = FakeCloudRepository(
        serverTime: now,
        initial: SyncStateSnapshot(
          activeGeneration: 'gen-1',
          cloudRevision: 0,
          minAvailableRevision: 0,
          cloudSchemaVersion: 1,
          syncProtocolVersion: 1,
          maintenanceState: MaintenanceState.idle,
          updatedAt: now,
        ),
      );
      final store = SyncStore(db, repo);
      final engine = SyncEngine(
        auth: OwnerAuthService(gateway),
        cloud: cloud,
        store: store,
        clock: TestClock(now),
      );

      // Offline preserves outbox.
      expect(
        (await engine.synchronize(approvedOwnerUid: 'synthetic-owner')).status,
        SyncCycleStatus.pausedOffline,
      );
      expect(await store.outboxOrdered(), hasLength(1));

      // Online push succeeds and empties outbox.
      gateway.networkUnavailable = false;
      final first = await engine.synchronize(
        approvedOwnerUid: 'synthetic-owner',
      );
      expect(first.status, SyncCycleStatus.completed);
      expect(first.confirmed, 1);
      expect(await store.outboxOrdered(), isEmpty);

      // Simulate crash during Sending where cloud already accepted op.
      await repo.changeLifecycle(
        operationId: 'pause-1',
        id: id,
        target: LifecycleState.paused,
        clock: TestClock(now + 10),
      );
      await store.markSending('pause-1');
      cloud.receipts['pause-1'] = CloudOperationReceipt(
        operationId: 'pause-1',
        dataGeneration: 'gen-1',
        cloudRevision: 2,
        entityType: 'lifecycle_transitions',
        entityKey: jsonEncode([id, 1]),
        deviceId: 'dev',
        operationType: 'insert',
        createdAt: now + 10,
      );
      final recovery = await engine.synchronize(
        approvedOwnerUid: 'synthetic-owner',
      );
      expect(recovery.recovered, 1);
      expect(await store.outboxOrdered(), isEmpty);

      // Quota exhaustion retains operation as Retry without discarding it.
      await repo.changeLifecycle(
        operationId: 'resume-1',
        id: id,
        target: LifecycleState.active,
        clock: TestClock(now + 20),
      );
      cloud.failNextMutation = SyncFailure.quotaExceeded;
      final quota = await engine.synchronize(
        approvedOwnerUid: 'synthetic-owner',
      );
      expect(quota.status, SyncCycleStatus.pausedQuota);
      expect((await store.outboxOrdered()).single.status, 'Retry');
      await db.close();
    },
  );

  test('blocks stale generation, preserves cursor floor, and handles dependent conflicts', () async {
    final db = await LocalDatabase.open(NativeDatabase.memory());
    final repo = DailyConstantsRepository(db);
    await DeviceInitService(db).bindAndInitialize(
      approvedOwnerUid: 'synthetic-owner',
      generation: 'gen-1',
      initialRevision: 0,
      clock: TestClock(now),
    );
    await repo.insertConstant(fixture(), LocalOperation('create-1'));
    final store = SyncStore(db, repo);
    final cloud = FakeCloudRepository(
      serverTime: now,
      initial: SyncStateSnapshot(
        activeGeneration: 'gen-2',
        cloudRevision: 5,
        minAvailableRevision: 0,
        cloudSchemaVersion: 1,
        syncProtocolVersion: 1,
        maintenanceState: MaintenanceState.idle,
        updatedAt: now,
      ),
    );
    final engine = SyncEngine(
      auth: OwnerAuthService(FakeGateway()),
      cloud: cloud,
      store: store,
      clock: TestClock(now),
    );
    final genMismatch = await engine.synchronize(
      approvedOwnerUid: 'synthetic-owner',
    );
    expect(genMismatch.status, SyncCycleStatus.requiresReinit);
    expect((await store.outboxOrdered()).single.status, 'Conflict');

    // Cursor below retention floor demands reinit without deleting local op.
    cloud.state = SyncStateSnapshot(
      activeGeneration: 'gen-1',
      cloudRevision: 100,
      minAvailableRevision: 50,
      cloudSchemaVersion: 1,
      syncProtocolVersion: 1,
      maintenanceState: MaintenanceState.idle,
      updatedAt: now,
    );
    final staleCursor = await engine.synchronize(
      approvedOwnerUid: 'synthetic-owner',
    );
    expect(staleCursor.failure, SyncFailure.cursorTooOld);
    expect(await store.outboxOrdered(), hasLength(1));

    // Conflict skips dependent op while independent op continues.
    await db.close();
    final db2 = await LocalDatabase.open(NativeDatabase.memory());
    final repo2 = DailyConstantsRepository(db2);
    await DeviceInitService(db2).bindAndInitialize(
      approvedOwnerUid: 'synthetic-owner',
      generation: 'gen-1',
      initialRevision: 0,
      clock: TestClock(now),
    );
    final store2 = SyncStore(db2, repo2);
    final cloud2 = FakeCloudRepository(
      serverTime: now,
      initial: SyncStateSnapshot(
        activeGeneration: 'gen-1',
        cloudRevision: 0,
        minAvailableRevision: 0,
        cloudSchemaVersion: 1,
        syncProtocolVersion: 1,
        maintenanceState: MaintenanceState.idle,
        updatedAt: now,
      ),
    )..conflictOnDifferentTotal = true;
    final outbox2 = LocalOutbox(db2);
    await repo2.insertConstant(
      fixture(key: otherId),
      LocalOperation('seed-other'),
    );
    await outbox2.commit(
      operation: LocalOperation('rec-conflict'),
      entity: 'daily_records',
      key: jsonEncode([id, date]),
      action: 'setValue',
      payload: const {
        'record': {'actual_value': 10},
      },
      createdAt: now,
      write: () async {},
    );
    await outbox2.commit(
      operation: LocalOperation(
        'rec-dependent',
        dependencies: const ['rec-conflict'],
      ),
      entity: 'daily_excuses',
      key: jsonEncode([id, date]),
      action: 'saveExcuse',
      payload: const {
        'excuse': {'reason': 'dep'},
      },
      createdAt: now,
      write: () async {},
    );
    await outbox2.commit(
      operation: LocalOperation('indep-op'),
      entity: 'daily_excuses',
      key: jsonEncode([otherId, date]),
      action: 'saveExcuse',
      payload: {
        'excuse': {
          'constant_id': otherId,
          'logical_date': date,
          'reason': 'ok',
          'recorded_at': now,
          'updated_at': now,
        },
      },
      createdAt: now,
      write: () async {},
    );
    final engine2 = SyncEngine(
      auth: OwnerAuthService(FakeGateway()),
      cloud: cloud2,
      store: store2,
      clock: TestClock(now),
    );
    final result = await engine2.synchronize(
      approvedOwnerUid: 'synthetic-owner',
    );
    expect(result.status, SyncCycleStatus.hasConflicts);
    expect(result.conflicts, 1);
    expect(result.skippedDependent, 1);
    expect(result.confirmed, 2);
    expect(cloud2.receipts.containsKey('indep-op'), isTrue);
    await db2.close();
  });

  test('permanent deletion requires archived + confirmation, commits tombstone first, and reports partial cleanup', () async {
    final db = await LocalDatabase.open(NativeDatabase.memory());
    final repo = DailyConstantsRepository(db);
    await DeviceInitService(db).bindAndInitialize(
      approvedOwnerUid: 'synthetic-owner',
      generation: 'gen-1',
      initialRevision: 0,
      clock: TestClock(now),
    );
    await repo.insertConstant(fixture(), LocalOperation('create-1'));
    final cloud = FakeCloudRepository(
      serverTime: now,
      initial: SyncStateSnapshot(
        activeGeneration: 'gen-1',
        cloudRevision: 0,
        minAvailableRevision: 0,
        cloudSchemaVersion: 1,
        syncProtocolVersion: 1,
        maintenanceState: MaintenanceState.idle,
        updatedAt: now,
      ),
    )..descendantsRemaining = 120;
    final store = SyncStore(db, repo);
    final engine = SyncEngine(
      auth: OwnerAuthService(FakeGateway()),
      cloud: cloud,
      store: store,
      clock: TestClock(now),
    );

    await expectLater(
      engine.deleteArchivedConstantPermanently(
        approvedOwnerUid: 'synthetic-owner',
        operationId: 'del-1',
        constantId: id,
        confirmed: false,
      ),
      throwsA(SyncFailure.confirmationRequired),
    );
    await expectLater(
      engine.deleteArchivedConstantPermanently(
        approvedOwnerUid: 'synthetic-owner',
        operationId: 'del-1',
        constantId: id,
        confirmed: true,
      ),
      throwsA(SyncFailure.notArchived),
    );

    await repo.changeLifecycle(
      operationId: 'archive-1',
      id: id,
      target: LifecycleState.archived,
      clock: TestClock(now + 10),
    );
    final deleted = await engine.deleteArchivedConstantPermanently(
      approvedOwnerUid: 'synthetic-owner',
      operationId: 'del-1',
      constantId: id,
      confirmed: true,
    );
    expect(deleted.cleanedDescendants, cleanupBatchSize);
    expect(deleted.cleanupComplete, isFalse);
    expect(await repo.constant(id), isNull);
    expect(await store.hasConstantTombstone('gen-1', id), isTrue);

    // Server time plausibility rejects implausible future device boundary.
    final priorCheckpoint =
        (await db.select(db.timeCheckpoint).get()).single.acceptedThrough;
    final futureBoundary = LogicalCalendar.dayStart('2027-01-10');
    await store.reconcileSharedCheckpoint(
      sharedBoundary: futureBoundary,
      serverUtcMs: now,
    );
    expect(
      (await db.select(db.timeCheckpoint).get()).single.acceptedThrough,
      priorCheckpoint,
    );
    await store.reconcileSharedCheckpoint(
      sharedBoundary: LogicalCalendar.dayStart('2026-12-20'),
      serverUtcMs: now,
    );
    expect(
      (await db.select(db.timeCheckpoint).get()).single.acceptedThrough,
      LogicalCalendar.dayStart('2026-12-20'),
    );
    await db.close();
  });

  test(
    'AC12: permanent deletion refuses offline, rolls back remote tx failure, resumes cleanup, and blocks revival',
    () async {
      final db = await LocalDatabase.open(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = DailyConstantsRepository(db);
      await DeviceInitService(db).bindAndInitialize(
        approvedOwnerUid: 'synthetic-owner',
        generation: 'gen-1',
        initialRevision: 0,
        clock: TestClock(now),
      );
      await repo.insertConstant(fixture(), LocalOperation('ac12-create'));
      await repo.changeLifecycle(
        operationId: 'ac12-archive',
        id: id,
        target: LifecycleState.archived,
        clock: TestClock(now + 10),
      );
      final cloud = FakeCloudRepository(
        serverTime: now,
        initial: SyncStateSnapshot(
          activeGeneration: 'gen-1',
          cloudRevision: 0,
          minAvailableRevision: 0,
          cloudSchemaVersion: 1,
          syncProtocolVersion: 1,
          maintenanceState: MaintenanceState.idle,
          updatedAt: now,
        ),
      )..descendantsRemaining = 3;
      final store = SyncStore(db, repo);
      final engine = SyncEngine(
        auth: OwnerAuthService(FakeGateway()),
        cloud: cloud,
        store: store,
        clock: TestClock(now + 20),
      );

      // 1. Offline refusal: archived constant preserved, zero tombstones.
      cloud.failReadState = SyncFailure.networkUnavailable;
      await expectLater(
        engine.deleteArchivedConstantPermanently(
          approvedOwnerUid: 'synthetic-owner',
          operationId: 'ac12-del-offline',
          constantId: id,
          confirmed: true,
        ),
        throwsA(SyncFailure.networkUnavailable),
      );
      expect(await repo.constant(id), isNotNull);
      expect(await store.hasConstantTombstone('gen-1', id), isFalse);
      expect(cloud.tombstones, isEmpty);

      // 2. Remote commit transaction failure: local state unchanged, zero tombstones.
      cloud.failCommitDeletion = SyncFailure.conflict;
      await expectLater(
        engine.deleteArchivedConstantPermanently(
          approvedOwnerUid: 'synthetic-owner',
          operationId: 'ac12-del-tx-fail',
          constantId: id,
          confirmed: true,
        ),
        throwsA(SyncFailure.conflict),
      );
      expect(await repo.constant(id), isNotNull);
      expect(await store.hasConstantTombstone('gen-1', id), isFalse);
      expect(cloud.tombstones, isEmpty);

      // 3. Interruption after remote tombstone commit: tombstone & local delete persist.
      cloud.failNextCleanup = SyncFailure.networkUnavailable;
      await expectLater(
        engine.deleteArchivedConstantPermanently(
          approvedOwnerUid: 'synthetic-owner',
          operationId: 'ac12-del-interrupt',
          constantId: id,
          confirmed: true,
        ),
        throwsA(SyncFailure.networkUnavailable),
      );
      expect(await repo.constant(id), isNull);
      expect(await store.hasConstantTombstone('gen-1', id), isTrue);
      expect(cloud.descendantsRemaining, 3);

      // 4. Resume descendant cleanup in bounded batches until zero remain.
      expect(
        await cloud.cleanupTombstonedDescendants(
          generation: 'gen-1',
          constantId: id,
          limit: 2,
        ),
        2,
      );
      expect(cloud.descendantsRemaining, 1);
      expect(
        await cloud.cleanupTombstonedDescendants(
          generation: 'gen-1',
          constantId: id,
          limit: 2,
        ),
        1,
      );
      expect(cloud.descendantsRemaining, 0);

      // 5. Stale mutation attempting to revive deleted constant is rejected.
      await expectLater(
        cloud.applyMutation(
          mutation: CloudOperationPayload(
            operationId: 'ac12-stale-revive',
            deviceId: 'other-device',
            entityType: 'daily_constants',
            entityKey: id,
            operationType: 'details',
            dataGeneration: 'gen-1',
            baseRevision: 0,
            payload: const {
              'constant': {'name': 'revived'},
            },
            createdAt: now + 30,
          ),
        ),
        throwsA(SyncFailure.conflict),
      );
      expect(await repo.constant(id), isNull);
    },
  );
}
