const int backupFormatVersion = 1;
const int backupChunkMaxBytes = 256 * 1024;
const int weeklyBackupRetention = 4;
const int manualBackupRetention = 2;
const int preRestoreBackupRetention = 1;
const int incompleteBackupRetentionDays = 7;

enum BackupType { weekly, manual, preRestore }

enum BackupStatus {
  preparing('Preparing'),
  uploading('Uploading'),
  verifying('Verifying'),
  complete('Complete'),
  failed('Failed'),
  deleting('Deleting');

  const BackupStatus(this.dbValue);
  final String dbValue;

  static BackupStatus fromDb(String raw) => values.firstWhere(
    (status) => status.dbValue == raw,
    orElse: () => throw FormatException('Unknown backup status: $raw'),
  );
}

enum BackupFailure implements Exception {
  invalidInput,
  emptyPassphrase,
  wrongPassphraseOrCorrupt,
  checksumMismatch,
  incompatibleVersion,
  missingChunks,
  storageThresholdExceeded,
  confirmationRequired,
  unauthenticated,
  maintenanceActive,
  pendingLocalChanges,
  snapshotInconsistent,
  invalidSnapshotData,
}

final class Argon2Params {
  const Argon2Params({
    required this.memoryKiB,
    required this.iterations,
    required this.parallelism,
  });

  /// Conservative OWASP baseline; benchmark on physical Android before release.
  const Argon2Params.production()
    : memoryKiB = 19456,
      iterations = 2,
      parallelism = 1;

  /// Fast parameters strictly for deterministic automated unit tests.
  const Argon2Params.test() : memoryKiB = 1024, iterations = 1, parallelism = 1;

  final int memoryKiB;
  final int iterations;
  final int parallelism;

  Map<String, int> toJson() => {
    'memoryKiB': memoryKiB,
    'iterations': iterations,
    'parallelism': parallelism,
  };

  static Argon2Params fromJson(Map<String, dynamic> json) {
    final memory = json['memoryKiB'];
    final iterations = json['iterations'];
    final parallelism = json['parallelism'];
    if (memory is! int ||
        memory < 256 ||
        iterations is! int ||
        iterations < 1 ||
        parallelism is! int ||
        parallelism < 1) {
      throw BackupFailure.wrongPassphraseOrCorrupt;
    }
    return Argon2Params(
      memoryKiB: memory,
      iterations: iterations,
      parallelism: parallelism,
    );
  }
}

final class BackupManifest {
  const BackupManifest({
    required this.backupId,
    required this.backupType,
    this.backupFormatVersion = 1,
    this.schemaVersion = 1,
    required this.specificationVersion,
    required this.appVersion,
    required this.sourceGeneration,
    required this.sourceRevision,
    required this.createdAt,
    this.completedAt,
    required this.chunkCount,
    required this.totalBytes,
    required this.checksum,
    required this.status,
    this.logicalWeek,
  });

  final String backupId;
  final BackupType backupType;
  final int backupFormatVersion;
  final int schemaVersion;
  final String specificationVersion;
  final String appVersion;
  final String sourceGeneration;
  final int sourceRevision;
  final int createdAt;
  final int? completedAt;
  final int chunkCount;
  final int totalBytes;
  final String checksum;
  final BackupStatus status;
  final String? logicalWeek;

  bool get isRestorable => status == BackupStatus.complete;

  BackupManifest copyWith({
    int? completedAt,
    int? chunkCount,
    int? totalBytes,
    String? checksum,
    BackupStatus? status,
  }) => BackupManifest(
    backupId: backupId,
    backupType: backupType,
    backupFormatVersion: backupFormatVersion,
    schemaVersion: schemaVersion,
    specificationVersion: specificationVersion,
    appVersion: appVersion,
    sourceGeneration: sourceGeneration,
    sourceRevision: sourceRevision,
    createdAt: createdAt,
    completedAt: completedAt ?? this.completedAt,
    chunkCount: chunkCount ?? this.chunkCount,
    totalBytes: totalBytes ?? this.totalBytes,
    checksum: checksum ?? this.checksum,
    status: status ?? this.status,
    logicalWeek: logicalWeek,
  );
}

final class BackupChunk {
  const BackupChunk({
    required this.chunkIndex,
    required this.data,
    required this.byteLength,
    required this.checksum,
  });

  final int chunkIndex;
  final String data;
  final int byteLength;
  final String checksum;
}

/// Consistent snapshot of all 6 domain tables plus generation tombstones.
final class BackupSnapshot {
  const BackupSnapshot({
    required this.sourceGeneration,
    required this.sourceRevision,
    required this.createdAt,
    required this.constants,
    required this.criteriaVersions,
    required this.dailyRecords,
    required this.dailyExcuses,
    required this.lifecycleTransitions,
    required this.timeCheckpoint,
    required this.tombstones,
    this.schemaVersion = 1,
    this.specificationVersion = '4.0.0',
  });

  final String sourceGeneration;
  final int sourceRevision;
  final int createdAt;
  final int schemaVersion;
  final String specificationVersion;
  final List<Map<String, Object?>> constants;
  final List<Map<String, Object?>> criteriaVersions;
  final List<Map<String, Object?>> dailyRecords;
  final List<Map<String, Object?>> dailyExcuses;
  final List<Map<String, Object?>> lifecycleTransitions;
  final Map<String, Object?>? timeCheckpoint;
  final List<Map<String, Object?>> tombstones;

  Map<String, Object?> toJson() => {
    'backup_format_version': backupFormatVersion,
    'schema_version': schemaVersion,
    'specification_version': specificationVersion,
    'source_generation': sourceGeneration,
    'source_revision': sourceRevision,
    'created_at': createdAt,
    'daily_constants': constants,
    'criteria_versions': criteriaVersions,
    'daily_records': dailyRecords,
    'daily_excuses': dailyExcuses,
    'lifecycle_transitions': lifecycleTransitions,
    'time_checkpoint': timeCheckpoint,
    'sync_tombstones': tombstones,
  };

  static BackupSnapshot fromJson(Map<String, dynamic> json) {
    if (json['backup_format_version'] != backupFormatVersion ||
        json['schema_version'] != 1) {
      throw BackupFailure.incompatibleVersion;
    }
    List<Map<String, Object?>> list(String key) {
      final raw = json[key];
      if (raw is! List) throw BackupFailure.invalidSnapshotData;
      return [
        for (final item in raw)
          item is Map
              ? Map<String, Object?>.from(item)
              : throw BackupFailure.invalidSnapshotData,
      ];
    }

    final gen = json['source_generation'];
    final rev = json['source_revision'];
    final created = json['created_at'];
    final cp = json['time_checkpoint'];
    if (gen is! String ||
        gen.isEmpty ||
        rev is! int ||
        rev < 0 ||
        created is! int ||
        (cp != null && cp is! Map)) {
      throw BackupFailure.invalidSnapshotData;
    }
    return BackupSnapshot(
      sourceGeneration: gen,
      sourceRevision: rev,
      createdAt: created,
      schemaVersion: json['schema_version'] as int,
      specificationVersion:
          (json['specification_version'] as String?) ?? '4.0.0',
      constants: list('daily_constants'),
      criteriaVersions: list('criteria_versions'),
      dailyRecords: list('daily_records'),
      dailyExcuses: list('daily_excuses'),
      lifecycleTransitions: list('lifecycle_transitions'),
      timeCheckpoint: cp == null ? null : Map<String, Object?>.from(cp as Map),
      tombstones: list('sync_tombstones'),
    );
  }
}
