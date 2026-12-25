import 'package:app/core/database/local_database.dart';
import 'package:app/core/time/logical_calendar.dart';
import 'package:app/features/sync/models/mod_sync.dart';
import 'package:uuid/uuid.dart';

import '../models/mod_backup.dart';
import '../repositories/backup_cloud_repository.dart';
import 'backup_codec.dart';

const int sparkStorageQuotaBytes = 1024 * 1024 * 1024;

/// Free client-side estimate against Spark's 1 GiB quota (not authoritative).
final class StorageUsageEstimate {
  const StorageUsageEstimate({
    required this.estimatedBytes,
    this.quotaBytes = sparkStorageQuotaBytes,
  });

  final int estimatedBytes;
  final int quotaBytes;
  double get ratio => quotaBytes <= 0 ? 1 : estimatedBytes / quotaBytes;
  bool get isWarning => ratio >= storageWarnThreshold;
  bool get isSuspended => ratio >= storageSuspendNonEssentialThreshold;
}

/// Manages consistent snapshots, chunked Spark cloud backups, weekly checks
/// and retention cleanup without deleting the sole valid backup prematurely.
/// Serializes cloud backup mutations so opportunistic weekly maintenance never
/// collides with manual backups, retention cleanup, or pre-restore snapshots.
final class BackupService {
  BackupService(this._cloud);
  final BackupCloudRepository _cloud;
  bool _busy = false;
  bool get isBusy => _busy;

  /// Estimates Spark storage consumption using only free manifest metadata
  /// plus the local snapshot size. Returns `null` when cloud metadata cannot
  /// be read so callers never report a fake zero.
  Future<StorageUsageEstimate?> estimateStorageUsage(
    BackupSnapshot localSnapshot,
  ) async {
    try {
      final manifests = await _cloud.listBackups();
      return _estimateFromManifests(manifests, localSnapshot);
    } catch (_) {
      return null;
    }
  }

  StorageUsageEstimate _estimateFromManifests(
    List<BackupManifest> manifests,
    BackupSnapshot localSnapshot,
  ) {
    final backupBytes = manifests.fold<int>(0, (sum, m) => sum + m.totalBytes);
    final liveBytes = BackupCodec.encodeSnapshot(localSnapshot).length;
    return StorageUsageEstimate(estimatedBytes: backupBytes + liveBytes);
  }

  /// Opportunistically creates the current week's backup (when below the 80%
  /// storage guard) and deletes backups eligible for retention cleanup.
  /// Returns `null` for `weeklyCreated` and `0` when cloud metadata is
  /// unreadable or another backup/restore operation is active.
  Future<({BackupManifest? weeklyCreated, int cleanedCount})>
  runScheduledMaintenance({
    required BackupSnapshot snapshot,
    required String appVersion,
    required int nowUtcMs,
  }) async {
    if (_busy) return (weeklyCreated: null, cleanedCount: 0);
    _busy = true;
    try {
      List<BackupManifest> manifests;
      try {
        manifests = await _cloud.listBackups();
      } catch (_) {
        return (weeklyCreated: null, cleanedCount: 0);
      }
      final estimate = _estimateFromManifests(manifests, snapshot);
      BackupManifest? created;
      if (!estimate.isSuspended) {
        created = await _ensureWeeklyBackupUnlocked(
          manifests: manifests,
          snapshot: snapshot,
          appVersion: appVersion,
          storageUtilization: estimate.ratio,
        );
      }
      final currentList = created == null ? manifests : [...manifests, created];
      final expired = planRetentionCleanup(currentList, nowUtcMs);
      var cleaned = 0;
      for (final manifest in expired) {
        await _deleteBackupUnlocked(manifest);
        cleaned++;
      }
      return (weeklyCreated: created, cleanedCount: cleaned);
    } finally {
      _busy = false;
    }
  }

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
    if (_busy) throw BackupFailure.maintenanceActive;
    _busy = true;
    try {
      return await _createCloudBackupUnlocked(
        type: type,
        snapshot: snapshot,
        appVersion: appVersion,
        storageUtilization: storageUtilization,
        backupId: backupId,
      );
    } finally {
      _busy = false;
    }
  }

  Future<BackupManifest> _createCloudBackupUnlocked({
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
    if (_busy) return null;
    _busy = true;
    try {
      final existing = await _cloud.listBackups();
      return await _ensureWeeklyBackupUnlocked(
        manifests: existing,
        snapshot: snapshot,
        appVersion: appVersion,
        storageUtilization: storageUtilization,
      );
    } finally {
      _busy = false;
    }
  }

  Future<BackupManifest?> _ensureWeeklyBackupUnlocked({
    required List<BackupManifest> manifests,
    required BackupSnapshot snapshot,
    required String appVersion,
    required double storageUtilization,
  }) async {
    final weekKey = LogicalCalendar.logicalDate(
      LogicalCalendar.weekStart(
        LogicalCalendar.logicalDate(snapshot.createdAt),
      ),
    );
    final alreadyDone = manifests.any(
      (b) =>
          b.backupType == BackupType.weekly &&
          b.status == BackupStatus.complete &&
          b.logicalWeek == weekKey,
    );
    if (alreadyDone) return null;
    return _createCloudBackupUnlocked(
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
  /// Transitions incomplete manifests to `Failed` first because Firestore rules
  /// forbid `Preparing|Uploading|Verifying -> Deleting` directly.
  Future<void> deleteBackup(BackupManifest manifest) async {
    if (_busy) throw BackupFailure.maintenanceActive;
    _busy = true;
    try {
      await _deleteBackupUnlocked(manifest);
    } finally {
      _busy = false;
    }
  }

  Future<void> _deleteBackupUnlocked(BackupManifest manifest) async {
    var current = manifest;
    if (current.status == BackupStatus.preparing ||
        current.status == BackupStatus.uploading ||
        current.status == BackupStatus.verifying) {
      current = current.copyWith(status: BackupStatus.failed);
      await _cloud.saveManifest(current);
    } else if (current.status == BackupStatus.complete) {
      current = current.copyWith(status: BackupStatus.deleting);
      await _cloud.saveManifest(current);
    }
    for (var i = 0; i < current.chunkCount; i++) {
      await _cloud.deleteChunk(current.backupId, i);
    }
    await _cloud.deleteManifest(current.backupId);
  }
}
