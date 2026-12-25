import '../models/mod_sync.dart';

/// Narrow cloud persistence boundary for TRSP v1 (implemented by Firestore or fakes).
abstract interface class CloudRepository {
  Future<SyncStateSnapshot?> readSyncState();

  Future<SyncStateSnapshot> bootstrapSyncState({
    required String generation,
    required int now,
  });

  Future<List<CloudChange>> pullChanges({
    required String generation,
    required int afterRevision,
    required int limit,
  });

  Future<CloudOperationReceipt?> readOperationReceipt({
    required String generation,
    required String operationId,
  });

  /// Implementations must execute atomically against active generation,
  /// enforce idempotency on [CloudOperationPayload.operationId], block
  /// tombstoned constants, and advance `cloud_revision` by 1.
  Future<CloudOperationReceipt> applyMutation({
    required CloudOperationPayload mutation,
  });

  Future<CloudTombstone?> readTombstone({
    required String generation,
    required String entityType,
    required String entityKey,
  });

  Future<CloudTombstone> commitConstantDeletion({
    required String generation,
    required String operationId,
    required String deviceId,
    required String constantId,
    required int deletedAt,
  });

  /// Deletes up to [limit] cloud descendants of a tombstoned constant.
  /// Returns the number deleted; callers resume while count == limit.
  Future<int> cleanupTombstonedDescendants({
    required String generation,
    required String constantId,
    required int limit,
  });

  /// Deletes up to [limit] confirmed operations strictly below [beforeRevision].
  Future<int> cleanupExpiredOperations({
    required String generation,
    required int beforeRevision,
    required int limit,
  });

  /// Writes and reads back a server timestamp probe (never cached client time).
  Future<int> verifyServerTime();
}
