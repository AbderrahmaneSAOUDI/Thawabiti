import 'package:app/core/database/local_database.dart';
import 'package:app/core/time/logical_calendar.dart';
import 'package:app/features/sync/models/mod_sync.dart';
import 'package:uuid/uuid.dart';

import '../models/mod_backup.dart';
import '../repositories/backup_cloud_repository.dart';
import 'backup_codec.dart';

/// Manages consistent snapshots, chunked Spark cloud backups, weekly checks
/// and retention cleanup without deleting the sole valid backup prematurely.
final class BackupService {
  const BackupService(this._cloud);
  final BackupCloudRepository _cloud;

  /// Captures a consistent local snapshot from one SQLite transaction.
  /// Cloud backups require [requireCleanOutbox] so pending local edits never
  /// mix into confirmed shared state.
  static Future<BackupSnapshot> captureLocalSnapshot(
    LocalDatabase db, {
    required String sourceGeneration,
    required int sourceRevision,
    required int createdAt,
    bool requireCleanOutbox = true,
  }) => db.transaction(() async {
    if (requireCleanOutbox) {
      final pending = await db.select(db.syncOutbox).get();
      if (pending.isNotEmpty) throw BackupFailure.pendingLocalChanges;
    }
    final constants = await db.select(db.dailyConstants).get();
    final criteria = await db.select(db.criteriaVersions).get();
    final records = await db.select(db.dailyRecords).get();
    final excuses = await db.select(db.dailyExcuses).get();
    final transitions = await db.select(db.lifecycleTransitions).get();
    final checkpoint = await (db.select(
      db.timeCheckpoint,
    )..where((c) => c.id.equals(1))).getSingleOrNull();
    final tombstones = await (db.select(
      db.syncTombstones,
    )..where((t) => t.dataGeneration.equals(sourceGeneration))).get();
    return BackupSnapshot(
      sourceGeneration: sourceGeneration,
      sourceRevision: sourceRevision,
      createdAt: createdAt,
      constants: [for (final r in constants) r.toJson()],
      criteriaVersions: [for (final r in criteria) r.toJson()],
      dailyRecords: [for (final r in records) r.toJson()],
      dailyExcuses: [for (final r in excuses) r.toJson()],
      lifecycleTransitions: [for (final r in transitions) r.toJson()],
      timeCheckpoint: checkpoint?.toJson(),
      tombstones: [for (final r in tombstones) r.toJson()],
    );
  });

  /// Creates and verifies a chunked cloud backup manifest.
  /// Suspends non-essential backups at the 80% storage threshold.
  Future<BackupManifest> createCloudBackup({
    required BackupType type,
    required BackupSnapshot snapshot,
    required String appVersion,
    required double storageUtilization,
    String? backupId,
  }) async {
    if (type != BackupType.preRestore &&
        storageUtilization >= storageSuspendNonEssentialThreshold) {
      throw BackupFailure.storageThresholdExceeded;
    }
    final id = backupId ?? const Uuid().v4();
    final raw = BackupCodec.encodeSnapshot(snapshot);
    final fullChecksum = await BackupCodec.sha256Hex(raw);
    final chunks = await BackupCodec.chunkBytes(raw);
    final logicalWeek = type == BackupType.weekly
        ? LogicalCalendar.logicalDate(
            LogicalCalendar.weekStart(
              LogicalCalendar.logicalDate(snapshot.createdAt),
            ),
          )
        : null;

    var manifest = BackupManifest(
      backupId: id,
      backupType: type,
      specificationVersion: snapshot.specificationVersion,
      appVersion: appVersion,
      sourceGeneration: snapshot.sourceGeneration,
      sourceRevision: snapshot.sourceRevision,
      createdAt: snapshot.createdAt,
      chunkCount: 0,
      totalBytes: 0,
      checksum: fullChecksum,
      status: BackupStatus.preparing,
      logicalWeek: logicalWeek,
    );
    await _cloud.saveManifest(manifest);

    try {
      manifest = manifest.copyWith(status: BackupStatus.uploading);
      await _cloud.saveManifest(manifest);
      for (final chunk in chunks) {
        await _cloud.uploadChunk(id, chunk);
      }
      manifest = manifest.copyWith(
        status: BackupStatus.verifying,
        chunkCount: chunks.length,
        totalBytes: raw.length,
      );
      await _cloud.saveManifest(manifest);

      final downloaded = await _cloud.downloadChunks(id);
      await BackupCodec.reassembleChunks(downloaded, manifest);

      manifest = manifest.copyWith(
        status: BackupStatus.complete,
        completedAt: snapshot.createdAt,
      );
      await _cloud.saveManifest(manifest);
      return manifest;
    } catch (_) {
      manifest = manifest.copyWith(status: BackupStatus.failed);
      await _cloud.saveManifest(manifest);
      rethrow;
    }
  }

  /// Creates the current Saturday–Friday weekly backup only if none completed.
  Future<BackupManifest?> ensureWeeklyBackup({
    required BackupSnapshot snapshot,
    required String appVersion,
    required double storageUtilization,
  }) async {
    final weekKey = LogicalCalendar.logicalDate(
      LogicalCalendar.weekStart(
        LogicalCalendar.logicalDate(snapshot.createdAt),
      ),
    );
    final existing = await _cloud.listBackups();
    final alreadyDone = existing.any(
      (b) =>
          b.backupType == BackupType.weekly &&
          b.status == BackupStatus.complete &&
          b.logicalWeek == weekKey,
    );
    if (alreadyDone) return null;
    return createCloudBackup(
      type: BackupType.weekly,
      snapshot: snapshot,
      appVersion: appVersion,
      storageUtilization: storageUtilization,
    );
  }

  /// Deterministic retention planner:
  /// - keeps latest 4 completed weekly backups
  /// - keeps latest 2 completed manual backups
  /// - keeps latest 1 completed pre-restore backup
  /// - flags incomplete/failed backups older than 7 days
  static List<BackupManifest> planRetentionCleanup(
    List<BackupManifest> manifests,
    int nowUtcMs,
  ) {
    final toDelete = <BackupManifest>[];
    final staleCutoff =
        nowUtcMs - incompleteBackupRetentionDays * Duration.millisecondsPerDay;

    void trimCompleted(BackupType type, int keep) {
      final completed =
          manifests
              .where((m) => m.backupType == type && m.isRestorable)
              .toList()
            ..sort(
              (a, b) => (b.completedAt ?? b.createdAt).compareTo(
                a.completedAt ?? a.createdAt,
              ),
            );
      if (completed.length > keep) {
        toDelete.addAll(completed.sublist(keep));
      }
    }

    trimCompleted(BackupType.weekly, weeklyBackupRetention);
    trimCompleted(BackupType.manual, manualBackupRetention);
    trimCompleted(BackupType.preRestore, preRestoreBackupRetention);

    for (final m in manifests) {
      if (!m.isRestorable && m.createdAt < staleCutoff) {
        toDelete.add(m);
      }
    }
    return toDelete;
  }

  /// Deletes chunks before deleting the manifest (matching Firestore rules).
  Future<void> deleteBackup(BackupManifest manifest) async {
    if (manifest.status != BackupStatus.failed &&
        manifest.status != BackupStatus.deleting) {
      await _cloud.saveManifest(
        manifest.copyWith(status: BackupStatus.deleting),
      );
    }
    for (var i = 0; i < manifest.chunkCount; i++) {
      await _cloud.deleteChunk(manifest.backupId, i);
    }
    await _cloud.deleteManifest(manifest.backupId);
  }
}
