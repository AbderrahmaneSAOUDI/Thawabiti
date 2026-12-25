import 'package:app/core/database/local_database.dart' hide TimeCheckpoint;
import 'package:app/core/time/clock.dart';
import 'package:app/core/time/mod_time_checkpoint.dart';
import 'package:app/features/auth/services/device_init_service.dart';
import 'package:app/features/auth/services/owner_auth_service.dart';
import 'package:app/features/daily_constants/repositories/daily_constants_repository.dart';
import 'package:app/features/sync/repositories/cloud_repository.dart';
import 'package:app/features/sync/repositories/sync_store.dart';
import 'package:drift/native.dart';

import '../models/mod_backup.dart';
import '../repositories/backup_cloud_repository.dart';
import 'backup_codec.dart';
import 'backup_service.dart';

/// Restores validated snapshots without reopening closed logical periods,
/// overwriting healthy stores on failure, or replaying old-generation ops.
final class RestoreService {
  const RestoreService({
    required this._auth,
    required this._cloud,
    required this._backupCloud,
    required this._backupService,
    required this._codec,
  });

  final OwnerAuthService _auth;
  final CloudRepository _cloud;
  final BackupCloudRepository _backupCloud;
  final BackupService _backupService;
  final BackupCodec _codec;

  /// Validates every row and foreign key in a disposable in-memory SQLite DB.
  static Future<void> validateSnapshotInMemory(BackupSnapshot snapshot) async {
    final scratch = await LocalDatabase.open(NativeDatabase.memory());
    try {
      await applyValidatedSnapshot(
        scratch,
        snapshot,
        preserveCheckpoint: false,
      );
    } catch (_) {
      throw BackupFailure.invalidSnapshotData;
    } finally {
      await scratch.close();
    }
  }

  /// Writes an already-validated snapshot atomically into [db].
  static Future<void> applyValidatedSnapshot(
    LocalDatabase db,
    BackupSnapshot snapshot, {
    required bool preserveCheckpoint,
  }) => db.transaction(() async {
    final existingCp = preserveCheckpoint
        ? await (db.select(
            db.timeCheckpoint,
          )..where((c) => c.id.equals(1))).getSingleOrNull()
        : null;
    await db.delete(db.lifecycleTransitions).go();
    await db.delete(db.dailyExcuses).go();
    await db.delete(db.dailyRecords).go();
    await db.delete(db.criteriaVersions).go();
    await db.delete(db.dailyConstants).go();
    for (final row in snapshot.constants) {
      await db.into(db.dailyConstants).insert(ConstantRow.fromJson(row));
    }
    for (final row in snapshot.criteriaVersions) {
      await db.into(db.criteriaVersions).insert(CriteriaRow.fromJson(row));
    }
    for (final row in snapshot.dailyRecords) {
      await db.into(db.dailyRecords).insert(RecordRow.fromJson(row));
    }
    for (final row in snapshot.dailyExcuses) {
      await db.into(db.dailyExcuses).insert(ExcuseRow.fromJson(row));
    }
    for (final row in snapshot.lifecycleTransitions) {
      await db
          .into(db.lifecycleTransitions)
          .insert(TransitionRow.fromJson(row));
    }
    for (final row in snapshot.tombstones) {
      await db
          .into(db.syncTombstones)
          .insertOnConflictUpdate(TombstoneRow.fromJson(row));
    }
    final incomingCp = snapshot.timeCheckpoint == null
        ? null
        : CheckpointRow.fromJson(snapshot.timeCheckpoint!).acceptedThrough;
    final candidates = [
      if (existingCp != null) existingCp.acceptedThrough,
      ?incomingCp,
    ];
    if (candidates.isNotEmpty) {
      final highest = candidates.reduce((a, b) => a > b ? a : b);
      TimeCheckpoint(highest);
      await db
          .into(db.timeCheckpoint)
          .insertOnConflictUpdate(
            CheckpointRow(id: 1, acceptedThrough: highest),
          );
    }
  });

  /// Decrypts, validates in scratch SQLite, and restores an external `.thawabiti`
  /// export while preserving closed logical periods and quarantining stale ops.
  Future<BackupSnapshot> restoreFromExternalExport({
    required String envelopeJson,
    required String passphrase,
    required LocalDatabase targetDb,
    required String approvedOwnerUid,
    required String newGeneration,
    required Clock clock,
  }) async {
    final snapshot = await _codec.decryptExternalExport(
      envelopeJson: envelopeJson,
      passphrase: passphrase,
    );
    await validateSnapshotInMemory(snapshot);
    await applyValidatedSnapshot(targetDb, snapshot, preserveCheckpoint: true);
    final store = SyncStore(targetDb, DailyConstantsRepository(targetDb));
    await store.quarantineStaleGeneration(
      newGeneration,
      snapshot.sourceRevision,
    );
    await DeviceInitService(targetDb).bindAndInitialize(
      approvedOwnerUid: approvedOwnerUid,
      generation: newGeneration,
      initialRevision: snapshot.sourceRevision,
      clock: clock,
    );
    return snapshot;
  }

  /// Historical cloud restore: authenticated online + explicit confirmation ->
  /// pre-restore backup -> staging generation -> validate -> atomic switch.
  Future<String> executeHistoricalCloudRestore({
    required String? approvedOwnerUid,
    required BackupManifest targetBackup,
    required BackupSnapshot currentConfirmedSnapshot,
    required String stagingGeneration,
    required String appVersion,
    required bool confirmed,
    required int nowUtcMs,
  }) async {
    if (!confirmed) throw BackupFailure.confirmationRequired;
    if (!targetBackup.isRestorable) throw BackupFailure.invalidInput;
    await _auth.verifySession(approvedOwnerUid);

    final state = await _cloud.readSyncState();
    if (state == null || state.activeGeneration == stagingGeneration) {
      throw BackupFailure.invalidInput;
    }

    final chunks = await _backupCloud.downloadChunks(targetBackup.backupId);
    final raw = await BackupCodec.reassembleChunks(chunks, targetBackup);
    final restored = BackupCodec.decodeSnapshot(raw);
    if (restored.sourceGeneration != targetBackup.sourceGeneration ||
        restored.sourceRevision != targetBackup.sourceRevision) {
      throw BackupFailure.invalidSnapshotData;
    }
    await validateSnapshotInMemory(restored);

    await _backupService.createCloudBackup(
      type: BackupType.preRestore,
      snapshot: currentConfirmedSnapshot,
      appVersion: appVersion,
      storageUtilization: 0,
    );

    await _backupCloud.enterRestoring(
      stagingGeneration: stagingGeneration,
      now: nowUtcMs,
    );
    try {
      await _backupCloud.writeStagingSnapshot(
        stagingGeneration: stagingGeneration,
        snapshot: restored,
      );
      await _backupCloud.enterSwitching(now: nowUtcMs);
      await _backupCloud.promoteGeneration(
        stagingGeneration: stagingGeneration,
        nextCloudRevision: state.cloudRevision + 1,
        now: nowUtcMs,
      );
      return stagingGeneration;
    } catch (_) {
      await _backupCloud.abortRestore(now: nowUtcMs);
      rethrow;
    }
  }
}
