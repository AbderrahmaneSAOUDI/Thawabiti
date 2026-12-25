import 'dart:convert';
import 'dart:math' as math;

const int syncProtocolVersion = 1;
const int cloudSchemaVersion = 1;
const int dailyReadBudget = 30000;
const int dailyWriteBudget = 10000;
const int dailyDeleteBudget = 10000;
const int pullPageSize = 100;
const int cleanupBatchSize = 100;
const double storageWarnThreshold = 0.60;
const double storageSuspendNonEssentialThreshold = 0.80;
const int operationRetentionDays = 90;

/// Operation lifecycle states matching `sync_outbox.status` in `schema.drift`.
enum SyncStatus {
  pending('Pending'),
  sending('Sending'),
  retry('Retry'),
  confirmed('Confirmed'),
  conflict('Conflict');

  const SyncStatus(this.dbValue);
  final String dbValue;

  static SyncStatus fromDb(String raw) => values.firstWhere(
    (status) => status.dbValue == raw,
    orElse: () => throw FormatException('Unknown sync status: $raw'),
  );
}

enum MaintenanceState {
  idle('Idle'),
  restoring('Restoring'),
  switching('Switching');

  const MaintenanceState(this.dbValue);
  final String dbValue;

  static MaintenanceState fromDb(String raw) => values.firstWhere(
    (state) => state.dbValue == raw,
    orElse: () => throw FormatException('Unknown maintenance state: $raw'),
  );
}

enum SyncFailure implements Exception {
  unauthenticated,
  networkUnavailable,
  permissionDenied,
  quotaExceeded,
  generationMismatch,
  cursorTooOld,
  maintenanceActive,
  validationFailed,
  clockContradiction,
  conflict,
  notArchived,
  confirmationRequired,
  staleOperation,
  incompatibleVersion;

  /// Permanent failures must never enter automatic infinite retry loops.
  bool get isPermanent => switch (this) {
    permissionDenied ||
    generationMismatch ||
    cursorTooOld ||
    validationFailed ||
    clockContradiction ||
    conflict ||
    notArchived ||
    confirmationRequired ||
    staleOperation ||
    incompatibleVersion => true,
    unauthenticated ||
    networkUnavailable ||
    quotaExceeded ||
    maintenanceActive => false,
  };
}

/// Approved TRSP v1 retry schedule: 5s, 15s, 30s, 1m, 2m, then capped at 15m.
final class RetryBackoff {
  const RetryBackoff([this._random]);

  static const schedule = <Duration>[
    Duration(seconds: 5),
    Duration(seconds: 15),
    Duration(seconds: 30),
    Duration(minutes: 1),
    Duration(minutes: 2),
    Duration(minutes: 15),
  ];

  final math.Random? _random;

  Duration delayForAttempt(int attemptCount) {
    final index = attemptCount <= 0
        ? 0
        : math.min(attemptCount - 1, schedule.length - 1);
    final baseMs = schedule[index].inMilliseconds;
    final jitterSource = _random;
    if (jitterSource == null) return Duration(milliseconds: baseMs);
    // Bounded ±10% jitter to avoid synchronized retry bursts.
    final jitterMs = ((jitterSource.nextDouble() * 0.2) - 0.1) * baseMs;
    return Duration(milliseconds: math.max(1000, (baseMs + jitterMs).round()));
  }
}

final class SyncStateSnapshot {
  const SyncStateSnapshot({
    required this.activeGeneration,
    this.stagingGeneration,
    required this.cloudRevision,
    required this.minAvailableRevision,
    required this.cloudSchemaVersion,
    required this.syncProtocolVersion,
    required this.maintenanceState,
    required this.updatedAt,
  });

  final String activeGeneration;
  final String? stagingGeneration;
  final int cloudRevision;
  final int minAvailableRevision;
  final int cloudSchemaVersion;
  final int syncProtocolVersion;
  final MaintenanceState maintenanceState;
  final int updatedAt;
}

final class CloudOperationPayload {
  const CloudOperationPayload({
    required this.operationId,
    required this.deviceId,
    required this.entityType,
    required this.entityKey,
    required this.operationType,
    required this.dataGeneration,
    required this.baseRevision,
    required this.payload,
    required this.createdAt,
  });

  final String operationId;
  final String deviceId;
  final String entityType;
  final String entityKey;
  final String operationType;
  final String dataGeneration;
  final int? baseRevision;
  final Map<String, Object?> payload;
  final int createdAt;
}

final class CloudOperationReceipt {
  const CloudOperationReceipt({
    required this.operationId,
    required this.dataGeneration,
    required this.cloudRevision,
    required this.entityType,
    required this.entityKey,
    required this.deviceId,
    required this.operationType,
    required this.createdAt,
  });

  final String operationId;
  final String dataGeneration;
  final int cloudRevision;
  final String entityType;
  final String entityKey;
  final String deviceId;
  final String operationType;
  final int createdAt;
}

final class CloudTombstone {
  const CloudTombstone({
    required this.entityType,
    required this.entityKey,
    required this.deletionRevision,
    required this.operationId,
    required this.deletedAt,
    required this.dataGeneration,
  });

  final String entityType;
  final String entityKey;
  final int deletionRevision;
  final String operationId;
  final int deletedAt;
  final String dataGeneration;
}

final class CloudChange {
  const CloudChange({
    required this.revision,
    required this.entityType,
    required this.entityKey,
    required this.operationId,
    required this.operationType,
    this.data,
    this.tombstone,
  });

  final int revision;
  final String entityType;
  final String entityKey;
  final String operationId;
  final String operationType;
  final Map<String, Object?>? data;
  final CloudTombstone? tombstone;

  bool get isDeletion => tombstone != null;
}

enum ConflictKind {
  independentMerge,
  identicalValues,
  differentRecordTotals,
  excuseAndRecordCoexist,
  differentExcuses,
  differentConstantDetails,
  removeVsEdit,
  nameVsCriteria,
  conflictingCriteriaVersions,
  conflictingLifecycleTransitions,
  tombstoneVsStaleEdit,
  staleGeneration,
}

enum ConflictAction {
  merge,
  unify,
  requireUserChoice,
  protectDeletion,
  blockStaleGeneration,
  revalidateLifecycle,
  blockUnsafeCriteria,
}

final class ConflictResolution {
  const ConflictResolution({
    required this.kind,
    required this.action,
    required this.reason,
    this.mergedPayload,
  });

  final ConflictKind kind;
  final ConflictAction action;
  final String reason;
  final Map<String, Object?>? mergedPayload;

  bool get autoResolved =>
      action == ConflictAction.merge || action == ConflictAction.unify;

  Map<String, Object?> toJson() => {
    'kind': kind.name,
    'action': action.name,
    'reason': reason,
    if (mergedPayload != null) 'mergedPayload': mergedPayload,
  };
}

enum UserChoiceKind { keepLocal, keepCloud, replace }

final class SyncConflict {
  const SyncConflict({
    required this.operationId,
    required this.entityType,
    required this.entityKey,
    required this.resolution,
    required this.cloudRevision,
    this.localPayload,
    this.cloudPayload,
  });

  final String operationId;
  final String entityType;
  final String entityKey;
  final ConflictResolution resolution;
  final int cloudRevision;
  final Map<String, Object?>? localPayload;
  final Map<String, Object?>? cloudPayload;

  String encode() => jsonEncode({
    'operationId': operationId,
    'entityType': entityType,
    'entityKey': entityKey,
    'cloudRevision': cloudRevision,
    'resolution': resolution.toJson(),
    if (localPayload != null) 'localPayload': localPayload,
    if (cloudPayload != null) 'cloudPayload': cloudPayload,
  });
}

/// App-side estimated budget guard against Spark daily quotas (not authoritative).
final class SyncBudgetTracker {
  SyncBudgetTracker({
    this.readLimit = dailyReadBudget,
    this.writeLimit = dailyWriteBudget,
    this.deleteLimit = dailyDeleteBudget,
  });

  final int readLimit;
  final int writeLimit;
  final int deleteLimit;
  int reads = 0;
  int writes = 0;
  int deletes = 0;

  bool canRead([int count = 1]) => reads + count <= readLimit;
  bool canWrite([int count = 1]) => writes + count <= writeLimit;
  bool canDelete([int count = 1]) => deletes + count <= deleteLimit;

  void consumeRead([int count = 1]) {
    if (!canRead(count)) throw SyncFailure.quotaExceeded;
    reads += count;
  }

  void consumeWrite([int count = 1]) {
    if (!canWrite(count)) throw SyncFailure.quotaExceeded;
    writes += count;
  }

  void consumeDelete([int count = 1]) {
    if (!canDelete(count)) throw SyncFailure.quotaExceeded;
    deletes += count;
  }
}

enum SyncCycleStatus {
  completed,
  alreadyRunning,
  unauthenticated,
  pausedOffline,
  pausedQuota,
  pausedMaintenance,
  requiresReinit,
  blockedClock,
  hasConflicts,
  failed,
}

final class SyncCycleResult {
  const SyncCycleResult({
    required this.status,
    this.pulled = 0,
    this.confirmed = 0,
    this.recovered = 0,
    this.conflicts = 0,
    this.skippedDependent = 0,
    this.lastRevision,
    this.serverTimePlausible,
    this.failure,
  });

  final SyncCycleStatus status;
  final int pulled;
  final int confirmed;
  final int recovered;
  final int conflicts;
  final int skippedDependent;
  final int? lastRevision;
  final bool? serverTimePlausible;
  final SyncFailure? failure;
}

final class PermanentDeletionResult {
  const PermanentDeletionResult({
    required this.constantId,
    required this.tombstoneRevision,
    required this.cleanedDescendants,
    required this.cleanupComplete,
  });

  final String constantId;
  final int tombstoneRevision;
  final int cleanedDescendants;
  final bool cleanupComplete;
}
