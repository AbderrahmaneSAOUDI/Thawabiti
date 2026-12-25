import 'dart:convert';
import 'dart:math' as math;

import 'package:app/core/database/local_database.dart';
import 'package:app/core/database/local_outbox.dart';
import 'package:app/core/time/logical_calendar.dart';
import 'package:app/features/auth/services/device_init_service.dart';
import 'package:app/features/auth/services/owner_auth_service.dart';
import 'package:app/features/backup/models/mod_backup.dart';
import 'package:app/features/backup/repositories/backup_cloud_repository.dart';
import 'package:app/features/backup/services/backup_codec.dart';
import 'package:app/features/backup/services/backup_service.dart';
import 'package:app/features/backup/services/restore_service.dart';
import 'package:app/features/daily_constants/repositories/daily_constants_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth/owner_auth_service_test.dart';
import '../daily_constants/repositories/fixtures.dart';
import '../sync/sync_engine_test.dart';

import 'package:app/features/sync/models/mod_sync.dart';

final class FakeBackupCloud implements BackupCloudRepository {
  final Map<String, BackupManifest> manifests = {};
  final Map<String, List<BackupChunk>> chunks = {};
  final List<String> events = [];
  bool failStagingWrite = false;
  bool failList = false;
  String activeGeneration = 'gen-1';
  String maintenance = 'Idle';

  @override
  Future<List<BackupManifest>> listBackups() async {
    if (failList) throw StateError('offline');
    return manifests.values.toList();
  }

  @override
  Future<void> saveManifest(BackupManifest manifest) async {
    manifests[manifest.backupId] = manifest;
    events.add(
      'manifest:${manifest.backupType.name}:${manifest.status.dbValue}',
    );
  }

  @override
  Future<void> uploadChunk(String backupId, BackupChunk chunk) async {
    (chunks[backupId] ??= []).add(chunk);
  }

  @override
  Future<List<BackupChunk>> downloadChunks(String backupId) async =>
      List.of(chunks[backupId] ?? const []);

  @override
  Future<void> deleteChunk(String backupId, int chunkIndex) async {
    events.add('deleteChunk:$backupId:$chunkIndex');
    chunks[backupId]?.removeWhere((c) => c.chunkIndex == chunkIndex);
  }

  @override
  Future<void> deleteManifest(String backupId) async {
    events.add('deleteManifest:$backupId');
    manifests.remove(backupId);
  }

  @override
  Future<void> enterRestoring({
    required String stagingGeneration,
    required int now,
  }) async {
    maintenance = 'Restoring';
    events.add('enterRestoring:$stagingGeneration');
  }

  @override
  Future<void> writeStagingSnapshot({
    required String stagingGeneration,
    required BackupSnapshot snapshot,
  }) async {
    if (failStagingWrite) throw StateError('simulated staging failure');
    events.add('writeStaging:$stagingGeneration');
  }

  @override
  Future<void> enterSwitching({required int now}) async {
    maintenance = 'Switching';
    events.add('enterSwitching');
  }

  @override
  Future<void> promoteGeneration({
    required String stagingGeneration,
    required int nextCloudRevision,
    required int now,
  }) async {
    activeGeneration = stagingGeneration;
    maintenance = 'Idle';
    events.add('promote:$stagingGeneration');
  }

  @override
  Future<void> abortRestore({required int now}) async {
    maintenance = 'Idle';
    events.add('abortRestore');
  }
}

void main() {
  test(
    'export filename uses fixed UTC+01:00 and chunks stay <= 256 KiB',
    () async {
      expect(
        BackupCodec.exportFilename(
          midnight + 90 * Duration.millisecondsPerMinute,
        ),
        'thawabiti-2026-12-19-0130.thawabiti',
      );
      final big = List<int>.generate(
        backupChunkMaxBytes * 2 + 17,
        (i) => i % 256,
      );
      final chunks = await BackupCodec.chunkBytes(big);
      expect(chunks, hasLength(3));
      expect(chunks.every((c) => c.byteLength <= backupChunkMaxBytes), isTrue);
      final manifest = BackupManifest(
        backupId: 'b1',
        backupType: BackupType.manual,
        specificationVersion: '4.0.0',
        appVersion: '1.30.130',
        sourceGeneration: 'gen-1',
        sourceRevision: 1,
        createdAt: now,
        chunkCount: chunks.length,
        totalBytes: big.length,
        checksum: await BackupCodec.sha256Hex(big),
        status: BackupStatus.verifying,
      );
      expect(await BackupCodec.reassembleChunks(chunks, manifest), big);
      await expectLater(
        BackupCodec.reassembleChunks(chunks.sublist(0, 2), manifest),
        throwsA(BackupFailure.missingChunks),
      );
      final tampered = [
        BackupChunk(
          chunkIndex: 0,
          data: chunks[0].data,
          byteLength: chunks[0].byteLength,
          checksum: 'deadbeef',
        ),
        chunks[1],
        chunks[2],
      ];
      await expectLater(
        BackupCodec.reassembleChunks(tampered, manifest),
        throwsA(BackupFailure.checksumMismatch),
      );
    },
  );

  test(
    'AES-256-GCM + Argon2id export rejects wrong passphrase and tampering',
    () async {
      final db = await LocalDatabase.open(NativeDatabase.memory());
      final repo = DailyConstantsRepository(db);
      await repo.insertConstant(fixture(), LocalOperation('create-1'));
      final snapshot = await BackupService.captureLocalSnapshot(
        db,
        sourceGeneration: 'gen-1',
        sourceRevision: 1,
        createdAt: now,
        requireCleanOutbox: false,
      );
      await db.close();

      final codec = BackupCodec(random: math.Random(42));
      const passphrase = 'correct horse battery staple';
      final envelope = await codec.encryptExternalExport(
        snapshot: snapshot,
        passphrase: passphrase,
        kdfParams: const Argon2Params.test(),
      );
      expect(envelope, isNot(contains(passphrase)));
      expect(envelope, isNot(contains('قراءة تجريبية')));

      final decoded = await codec.decryptExternalExport(
        envelopeJson: envelope,
        passphrase: passphrase,
      );
      expect(decoded.constants, hasLength(1));
      expect(decoded.constants.single['name'], 'قراءة تجريبية');

      await expectLater(
        codec.decryptExternalExport(
          envelopeJson: envelope,
          passphrase: 'wrong passphrase',
        ),
        throwsA(BackupFailure.wrongPassphraseOrCorrupt),
      );

      final map = jsonDecode(envelope) as Map<String, dynamic>;
      final ct = base64Decode(map['ciphertext_b64'] as String);
      ct[0] ^= 0x01;
      map['ciphertext_b64'] = base64Encode(ct);
      await expectLater(
        codec.decryptExternalExport(
          envelopeJson: jsonEncode(map),
          passphrase: passphrase,
        ),
        throwsA(BackupFailure.wrongPassphraseOrCorrupt),
      );
    },
  );

  test('cloud backups enforce threshold, weekly dedupe, retention and delete order', () async {
    final backupCloud = FakeBackupCloud();
    final service = BackupService(backupCloud);
    final snapshot = BackupSnapshot(
      sourceGeneration: 'gen-1',
      sourceRevision: 2,
      createdAt: now,
      constants: const [],
      criteriaVersions: const [],
      dailyRecords: const [],
      dailyExcuses: const [],
      lifecycleTransitions: const [],
      timeCheckpoint: null,
      tombstones: const [],
    );

    await expectLater(
      service.createCloudBackup(
        type: BackupType.manual,
        snapshot: snapshot,
        appVersion: '1.30.130',
        storageUtilization: 0.85,
      ),
      throwsA(BackupFailure.storageThresholdExceeded),
    );

    final weekly = await service.ensureWeeklyBackup(
      snapshot: snapshot,
      appVersion: '1.30.130',
      storageUtilization: 0.2,
    );
    expect(weekly, isNotNull);
    expect(weekly!.status, BackupStatus.complete);
    expect(
      await service.ensureWeeklyBackup(
        snapshot: snapshot,
        appVersion: '1.30.130',
        storageUtilization: 0.2,
      ),
      isNull,
    );

    backupCloud.events.clear();
    await service.deleteBackup(weekly);
    expect(
      backupCloud.events.indexOf('deleteChunk:${weekly.backupId}:0'),
      lessThan(backupCloud.events.indexOf('deleteManifest:${weekly.backupId}')),
    );

    BackupManifest make(BackupType type, String bid, int ts, BackupStatus st) =>
        BackupManifest(
          backupId: bid,
          backupType: type,
          specificationVersion: '4.0.0',
          appVersion: '1.30.130',
          sourceGeneration: 'gen-1',
          sourceRevision: 1,
          createdAt: ts,
          completedAt: st == BackupStatus.complete ? ts : null,
          chunkCount: 1,
          totalBytes: 10,
          checksum: 'abc',
          status: st,
        );
    final list = [
      for (var n = 1; n <= 6; n++)
        make(BackupType.weekly, 'w$n', now + n * 1000, BackupStatus.complete),
      for (var n = 1; n <= 3; n++)
        make(BackupType.manual, 'm$n', now + n * 1000, BackupStatus.complete),
      for (var n = 1; n <= 2; n++)
        make(
          BackupType.preRestore,
          'p$n',
          now + n * 1000,
          BackupStatus.complete,
        ),
      make(
        BackupType.manual,
        'stale',
        now - 8 * Duration.millisecondsPerDay,
        BackupStatus.failed,
      ),
    ];
    final expired = BackupService.planRetentionCleanup(list, now + 10000);
    expect(
      expired.map((m) => m.backupId),
      unorderedEquals(['w1', 'w2', 'm1', 'p1', 'stale']),
    );
  });

  test('external and historical restores preserve closed checkpoint and abort safely', () async {
    final sourceDb = await LocalDatabase.open(NativeDatabase.memory());
    await DailyConstantsRepository(sourceDb)
        .insertConstant(fixture(), LocalOperation('seed'));
    final snapshot = await BackupService.captureLocalSnapshot(
      sourceDb,
      sourceGeneration: 'gen-1',
      sourceRevision: 1,
      createdAt: now,
      requireCleanOutbox: false,
    );
    await sourceDb.close();

    // Corrupt FK snapshot rejected before touching target DB.
    final badSnapshot = BackupSnapshot(
      sourceGeneration: 'gen-1',
      sourceRevision: 1,
      createdAt: now,
      constants: const [],
      criteriaVersions: snapshot.criteriaVersions,
      dailyRecords: const [],
      dailyExcuses: const [],
      lifecycleTransitions: const [],
      timeCheckpoint: null,
      tombstones: const [],
    );
    await expectLater(
      RestoreService.validateSnapshotInMemory(badSnapshot),
      throwsA(BackupFailure.invalidSnapshotData),
    );

    final codec = BackupCodec(random: math.Random(7));
    final envelope = await codec.encryptExternalExport(
      snapshot: snapshot,
      passphrase: 'secret',
      kdfParams: const Argon2Params.test(),
    );

    final targetDb = await LocalDatabase.open(NativeDatabase.memory());
    await DeviceInitService(targetDb).bindAndInitialize(
      approvedOwnerUid: 'synthetic-owner',
      generation: 'gen-1',
      initialRevision: 1,
      clock: TestClock(now),
    );
    final higherBoundary = LogicalCalendar.dayStart('2026-12-25');
    await targetDb
        .into(targetDb.timeCheckpoint)
        .insert(CheckpointRow(id: 1, acceptedThrough: higherBoundary));
    await LocalOutbox(targetDb).commit(
      operation: LocalOperation('old-op'),
      entity: 'daily_excuses',
      key: '["$id","$date"]',
      action: 'saveExcuse',
      payload: const {'reason': 'old'},
      createdAt: now,
      write: () async {},
    );

    final backupCloud = FakeBackupCloud();
    final backupService = BackupService(backupCloud);
    final syncCloud = FakeCloudRepository(
      serverTime: now,
      initial: SyncStateSnapshot(
        activeGeneration: 'gen-1',
        cloudRevision: 1,
        minAvailableRevision: 0,
        cloudSchemaVersion: 1,
        syncProtocolVersion: 1,
        maintenanceState: MaintenanceState.idle,
        updatedAt: now,
      ),
    );
    final restore = RestoreService(
      auth: OwnerAuthService(FakeGateway()),
      cloud: syncCloud,
      backupCloud: backupCloud,
      backupService: backupService,
      codec: codec,
    );

    await restore.restoreFromExternalExport(
      envelopeJson: envelope,
      passphrase: 'secret',
      targetDb: targetDb,
      approvedOwnerUid: 'synthetic-owner',
      newGeneration: 'gen-restored',
      clock: TestClock(higherBoundary),
    );
    expect(
      (await targetDb.select(targetDb.timeCheckpoint).get())
          .single
          .acceptedThrough,
      higherBoundary,
    );
    expect(
      (await targetDb.select(targetDb.syncOutbox).get()).single.status,
      'Conflict',
    );
    await targetDb.close();

    // Historical cloud restore: failure aborts cleanly; success promotes atomically.
    final backup = await backupService.createCloudBackup(
      type: BackupType.manual,
      snapshot: snapshot,
      appVersion: '1.30.130',
      storageUtilization: 0.1,
    );
    backupCloud.failStagingWrite = true;
    await expectLater(
      restore.executeHistoricalCloudRestore(
        approvedOwnerUid: 'synthetic-owner',
        targetBackup: backup,
        currentConfirmedSnapshot: snapshot,
        stagingGeneration: 'gen-2',
        appVersion: '1.30.130',
        confirmed: true,
        nowUtcMs: now,
      ),
      throwsStateError,
    );
    expect(backupCloud.activeGeneration, 'gen-1');
    expect(backupCloud.maintenance, 'Idle');
    expect(backupCloud.events.last, 'abortRestore');

    backupCloud.failStagingWrite = false;
    final promoted = await restore.executeHistoricalCloudRestore(
      approvedOwnerUid: 'synthetic-owner',
      targetBackup: backup,
      currentConfirmedSnapshot: snapshot,
      stagingGeneration: 'gen-2',
      appVersion: '1.30.130',
      confirmed: true,
      nowUtcMs: now,
    );
    expect(promoted, 'gen-2');
    expect(backupCloud.activeGeneration, 'gen-2');
    expect(backupCloud.maintenance, 'Idle');
  });

  test('storage estimate, scheduled maintenance and stale Preparing delete transition', () async {
    final backupCloud = FakeBackupCloud();
    final service = BackupService(backupCloud);
    final snapshot = BackupSnapshot(
      sourceGeneration: 'gen-1',
      sourceRevision: 3,
      createdAt: now,
      constants: const [],
      criteriaVersions: const [],
      dailyRecords: const [],
      dailyExcuses: const [],
      lifecycleTransitions: const [],
      timeCheckpoint: null,
      tombstones: const [],
    );

    // Offline listBackups returns null (never fake zero) and quiet maintenance.
    backupCloud.failList = true;
    expect(await service.estimateStorageUsage(snapshot), isNull);
    final offlineResult = await service.runScheduledMaintenance(
      snapshot: snapshot,
      appVersion: '1.30.135',
      nowUtcMs: now,
    );
    expect(offlineResult.weeklyCreated, isNull);
    expect(offlineResult.cleanedCount, 0);
    backupCloud.failList = false;

    // Real estimate sums manifests + live snapshot bytes and flags >=60% / >=80%.
    backupCloud.manifests['huge'] = BackupManifest(
      backupId: 'huge',
      backupType: BackupType.manual,
      specificationVersion: '4.0.0',
      appVersion: '1.30.135',
      sourceGeneration: 'gen-1',
      sourceRevision: 1,
      createdAt: now,
      completedAt: now,
      chunkCount: 0,
      totalBytes: (sparkStorageQuotaBytes * 0.85).round(),
      checksum: 'abc',
      status: BackupStatus.complete,
    );
    final high = await service.estimateStorageUsage(snapshot);
    expect(high, isNotNull);
    expect(high!.isWarning, isTrue);
    expect(high.isSuspended, isTrue);
    // Suspended >=80% skips creating weekly backup.
    final suspendedMaint = await service.runScheduledMaintenance(
      snapshot: snapshot,
      appVersion: '1.30.135',
      nowUtcMs: now,
    );
    expect(suspendedMaint.weeklyCreated, isNull);

    // Drop below 80%, seed stale Preparing backup older than 7 days.
    backupCloud.manifests.clear();
    final stalePreparing = BackupManifest(
      backupId: 'stale-prep',
      backupType: BackupType.manual,
      specificationVersion: '4.0.0',
      appVersion: '1.30.135',
      sourceGeneration: 'gen-1',
      sourceRevision: 1,
      createdAt: now - 8 * Duration.millisecondsPerDay,
      chunkCount: 0,
      totalBytes: 100,
      checksum: 'pending',
      status: BackupStatus.preparing,
    );
    backupCloud.manifests['stale-prep'] = stalePreparing;
    backupCloud.events.clear();
    final maint = await service.runScheduledMaintenance(
      snapshot: snapshot,
      appVersion: '1.30.135',
      nowUtcMs: now,
    );
    expect(maint.weeklyCreated, isNotNull);
    expect(maint.cleanedCount, 1);
    expect(backupCloud.manifests.containsKey('stale-prep'), isFalse);
    final failedIdx = backupCloud.events.indexOf('manifest:manual:Failed');
    final deletedIdx = backupCloud.events.indexOf('deleteManifest:stale-prep');
    expect(failedIdx, greaterThanOrEqualTo(0));
    expect(deletedIdx, greaterThan(failedIdx));
    expect(backupCloud.events.contains('manifest:manual:Deleting'), isFalse);
  });

  test('BackupService serializes overlapping operations and RestoreService verifies manifest metadata', () async {
    final backupCloud = FakeBackupCloud();
    final service = BackupService(backupCloud);
    final snap = BackupSnapshot(
      sourceGeneration: 'gen-1',
      sourceRevision: 5,
      createdAt: now,
      constants: const [],
      criteriaVersions: const [],
      dailyRecords: const [],
      dailyExcuses: const [],
      lifecycleTransitions: const [],
      timeCheckpoint: null,
      tombstones: const [],
    );
    final raw = BackupCodec.encodeSnapshot(snap);
    final chunks = await BackupCodec.chunkBytes(raw);
    backupCloud.chunks['mismatch'] = chunks;
    final mismatchedManifest = BackupManifest(
      backupId: 'mismatch',
      backupType: BackupType.manual,
      specificationVersion: '4.0.0',
      appVersion: '1.30.136',
      sourceGeneration: 'gen-other',
      sourceRevision: 5,
      createdAt: now,
      completedAt: now,
      chunkCount: chunks.length,
      totalBytes: raw.length,
      checksum: await BackupCodec.sha256Hex(raw),
      status: BackupStatus.complete,
    );
    backupCloud.manifests['mismatch'] = mismatchedManifest;
    final restore = RestoreService(
      auth: OwnerAuthService(FakeGateway()),
      cloud: FakeCloudRepository(
        serverTime: now,
        initial: SyncStateSnapshot(
          activeGeneration: 'gen-1',
          cloudRevision: 5,
          minAvailableRevision: 0,
          cloudSchemaVersion: 1,
          syncProtocolVersion: 1,
          maintenanceState: MaintenanceState.idle,
          updatedAt: now,
        ),
      ),
      backupCloud: backupCloud,
      backupService: service,
      codec: BackupCodec(random: math.Random(9)),
    );
    await expectLater(
      restore.executeHistoricalCloudRestore(
        approvedOwnerUid: 'synthetic-owner',
        targetBackup: mismatchedManifest,
        currentConfirmedSnapshot: snap,
        stagingGeneration: 'gen-2',
        appVersion: '1.30.136',
        confirmed: true,
        nowUtcMs: now,
      ),
      throwsA(BackupFailure.invalidSnapshotData),
    );
    expect(backupCloud.maintenance, 'Idle');

    final first = service.createCloudBackup(
      type: BackupType.manual,
      snapshot: snap,
      appVersion: '1.30.136',
      storageUtilization: 0.1,
    );
    await expectLater(
      service.createCloudBackup(
        type: BackupType.manual,
        snapshot: snap,
        appVersion: '1.30.136',
        storageUtilization: 0.1,
      ),
      throwsA(BackupFailure.maintenanceActive),
    );
    expect((await first).status, BackupStatus.complete);
  });
}
