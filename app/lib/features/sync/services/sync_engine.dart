import 'dart:convert';

import 'package:app/core/database/local_database.dart';
import 'package:app/core/time/clock.dart';
import 'package:app/features/auth/services/owner_auth_service.dart';

import '../models/mod_sync.dart';
import '../repositories/cloud_repository.dart';
import '../repositories/sync_store.dart';
import 'conflict_resolver.dart';

/// TRSP v1 coordinator: one active cycle per device, local-first durability,
/// idempotent crash recovery, conflict preservation, and generation safety.
final class SyncEngine {
  SyncEngine({
    required this._auth,
    required this._cloud,
    required this._store,
    required this._clock,
    this._resolver = const ConflictResolver(),
    SyncBudgetTracker? budget,
  }) : _budget = budget ?? SyncBudgetTracker();

  final OwnerAuthService _auth;
  final CloudRepository _cloud;
  final SyncStore _store;
  final Clock _clock;
  final ConflictResolver _resolver;
  final SyncBudgetTracker _budget;
  bool _running = false;

  Future<SyncCycleResult> synchronize({
    required String? approvedOwnerUid,
  }) async {
    if (_running) {
      return const SyncCycleResult(status: SyncCycleStatus.alreadyRunning);
    }
    _running = true;
    try {
      // 1. Verify refreshed owner identity and connectivity.
      try {
        await _auth.verifySession(approvedOwnerUid);
      } on OwnerAuthFailure catch (error) {
        return error == OwnerAuthFailure.networkUnavailable
            ? const SyncCycleResult(status: SyncCycleStatus.pausedOffline)
            : const SyncCycleResult(
                status: SyncCycleStatus.unauthenticated,
                failure: SyncFailure.unauthenticated,
              );
      }

      // 2. Read shared sync state and verify versions/maintenance mode.
      _budget.consumeRead();
      final state = await _cloud.readSyncState();
      if (state == null) {
        return const SyncCycleResult(
          status: SyncCycleStatus.requiresReinit,
          failure: SyncFailure.generationMismatch,
        );
      }
      if (state.cloudSchemaVersion != cloudSchemaVersion ||
          state.syncProtocolVersion != syncProtocolVersion) {
        return const SyncCycleResult(
          status: SyncCycleStatus.failed,
          failure: SyncFailure.incompatibleVersion,
        );
      }
      if (state.maintenanceState != MaintenanceState.idle) {
        return SyncCycleResult(
          status: SyncCycleStatus.pausedMaintenance,
          lastRevision: state.cloudRevision,
          failure: SyncFailure.maintenanceActive,
        );
      }

      // 3. Validate generation binding and quarantine stale-generation ops.
      final localGeneration = await _store.currentGeneration();
      if (localGeneration == null ||
          localGeneration != state.activeGeneration) {
        final quarantined = await _store.quarantineStaleGeneration(
          state.activeGeneration,
          state.cloudRevision,
        );
        return SyncCycleResult(
          status: SyncCycleStatus.requiresReinit,
          conflicts: quarantined,
          lastRevision: state.cloudRevision,
          failure: SyncFailure.generationMismatch,
        );
      }

      // 4. Validate incremental pull cursor against retention floor.
      var cursor = await _store.lastPulledRevision();
      if (cursor < state.minAvailableRevision) {
        return SyncCycleResult(
          status: SyncCycleStatus.requiresReinit,
          lastRevision: state.cloudRevision,
          failure: SyncFailure.cursorTooOld,
        );
      }

      final now = _clock.nowUtcMs();
      var pulled = 0;
      var confirmed = 0;
      var recovered = 0;
      var conflicts = 0;
      var skippedDependent = 0;

      // 5. Incremental pull + conflict detection before pushing local ops.
      final pullResult = await _pullAll(
        generation: state.activeGeneration,
        afterRevision: cursor,
        cloudRevision: state.cloudRevision,
        now: now,
      );
      pulled += pullResult.pulled;
      conflicts += pullResult.conflicts;
      cursor = pullResult.cursor;

      // 6. Recover in-flight Sending operations before pushing pending ops.
      var pushCursor = cursor;
      final blockedOps = <String>{};
      final confirmedDeps =
          <String, ({String entityType, String entityKey, int revision})>{};
      final outbox = await _store.outboxOrdered();
      for (final op in outbox) {
        if (op.status == SyncStatus.conflict.dbValue) {
          blockedOps.add(op.operationId);
          continue;
        }
        if (op.status == SyncStatus.sending.dbValue) {
          _budget.consumeRead();
          final receipt = await _cloud.readOperationReceipt(
            generation: state.activeGeneration,
            operationId: op.operationId,
          );
          if (receipt != null) {
            await _store.markConfirmed(receipt);
            confirmedDeps[receipt.operationId] = (
              entityType: receipt.entityType,
              entityKey: receipt.entityKey,
              revision: receipt.cloudRevision,
            );
            if (receipt.cloudRevision > pushCursor) {
              pushCursor = receipt.cloudRevision;
            }
            recovered++;
            confirmed++;
            continue;
          }
        }
        if (op.dataGeneration != null &&
            op.dataGeneration != state.activeGeneration) {
          await _store.markConflict(
            SyncConflict(
              operationId: op.operationId,
              entityType: op.entityType,
              entityKey: op.entityKey,
              cloudRevision: cursor,
              resolution: const ConflictResolution(
                kind: ConflictKind.staleGeneration,
                action: ConflictAction.blockStaleGeneration,
                reason: 'Operation belongs to a superseded data generation.',
              ),
              localPayload: jsonDecode(op.payload) as Map<String, Object?>,
            ),
          );
          blockedOps.add(op.operationId);
          conflicts++;
          continue;
        }
        final deps = (jsonDecode(op.dependencies) as List<dynamic>)
            .cast<String>();
        if (deps.any(blockedOps.contains)) {
          skippedDependent++;
          blockedOps.add(op.operationId);
          continue;
        }
        final tombstoned = await _store.hasConstantTombstone(
          state.activeGeneration,
          op.entityType == 'daily_constants'
              ? op.entityKey
              : _extractConstantId(op),
        );
        if (tombstoned) {
          await _store.markConflict(
            SyncConflict(
              operationId: op.operationId,
              entityType: op.entityType,
              entityKey: op.entityKey,
              cloudRevision: cursor,
              resolution: const ConflictResolution(
                kind: ConflictKind.tombstoneVsStaleEdit,
                action: ConflictAction.protectDeletion,
                reason: 'Constant was permanently deleted in the active generation.',
              ),
              localPayload: jsonDecode(op.payload) as Map<String, Object?>,
            ),
          );
          blockedOps.add(op.operationId);
          conflicts++;
          continue;
        }
        var effectiveBase = op.baseRevision;
        for (final depId in deps) {
          final confirmedDep = confirmedDeps[depId];
          if (confirmedDep != null &&
              confirmedDep.entityType == op.entityType &&
              confirmedDep.entityKey == op.entityKey &&
              (effectiveBase == null ||
                  confirmedDep.revision > effectiveBase)) {
            effectiveBase = confirmedDep.revision;
          }
        }
        await _store.markSending(op.operationId);
        try {
          _budget.consumeWrite();
          final receipt = await _cloud.applyMutation(
            mutation: CloudOperationPayload(
              operationId: op.operationId,
              deviceId: op.deviceId,
              entityType: op.entityType,
              entityKey: op.entityKey,
              operationType: op.operationType,
              dataGeneration: state.activeGeneration,
              baseRevision: effectiveBase,
              payload: jsonDecode(op.payload) as Map<String, Object?>,
              createdAt: op.createdAt,
            ),
          );
          await _store.markConfirmed(receipt);
          confirmedDeps[receipt.operationId] = (
            entityType: receipt.entityType,
            entityKey: receipt.entityKey,
            revision: receipt.cloudRevision,
          );
          if (receipt.cloudRevision > pushCursor) {
            pushCursor = receipt.cloudRevision;
          }
          confirmed++;
        } on SyncFailure catch (error) {
          if (error == SyncFailure.conflict) {
            await _store.markConflict(
              SyncConflict(
                operationId: op.operationId,
                entityType: op.entityType,
                entityKey: op.entityKey,
                cloudRevision: pushCursor,
                resolution: const ConflictResolution(
                  kind: ConflictKind.differentRecordTotals,
                  action: ConflictAction.requireUserChoice,
                  reason: 'Server rejected mutation due to revision conflict.',
                ),
                localPayload: jsonDecode(op.payload) as Map<String, Object?>,
              ),
            );
            blockedOps.add(op.operationId);
            conflicts++;
          } else if (error == SyncFailure.quotaExceeded ||
              error == SyncFailure.networkUnavailable) {
            await _store.markRetry(op.operationId, error.name);
            rethrow;
          } else if (error.isPermanent) {
            await _store.markConflict(
              SyncConflict(
                operationId: op.operationId,
                entityType: op.entityType,
                entityKey: op.entityKey,
                cloudRevision: pushCursor,
                resolution: ConflictResolution(
                  kind: ConflictKind.conflictingLifecycleTransitions,
                  action: ConflictAction.revalidateLifecycle,
                  reason: 'Permanent failure: ${error.name}.',
                ),
                localPayload: jsonDecode(op.payload) as Map<String, Object?>,
              ),
            );
            blockedOps.add(op.operationId);
            conflicts++;
          } else {
            await _store.markRetry(op.operationId, error.name);
            blockedOps.add(op.operationId);
          }
        }
      }

      // 7. Final pull after push to receive concurrent confirmations/changes.
      final finalPull = await _pullAll(
        generation: state.activeGeneration,
        afterRevision: cursor,
        cloudRevision: state.cloudRevision,
        now: now,
      );
      pulled += finalPull.pulled;
      conflicts += finalPull.conflicts;
      cursor = finalPull.cursor;
      await _store.setLastPulledRevision(cursor, now);

      // 8. Online server-time plausibility check (never rewrites fact timestamps).
      _budget.consumeWrite();
      _budget.consumeRead();
      final serverTime = await _cloud.verifyServerTime();
      final plausible = await _store.isLocalCheckpointPlausible(serverTime);

      return SyncCycleResult(
        status: conflicts > 0
            ? SyncCycleStatus.hasConflicts
            : SyncCycleStatus.completed,
        pulled: pulled,
        confirmed: confirmed,
        recovered: recovered,
        conflicts: conflicts,
        skippedDependent: skippedDependent,
        lastRevision: cursor,
        serverTimePlausible: plausible,
      );
    } on SyncFailure catch (error) {
      return SyncCycleResult(
        status: switch (error) {
          SyncFailure.quotaExceeded => SyncCycleStatus.pausedQuota,
          SyncFailure.networkUnavailable => SyncCycleStatus.pausedOffline,
          SyncFailure.maintenanceActive => SyncCycleStatus.pausedMaintenance,
          SyncFailure.generationMismatch ||
          SyncFailure.cursorTooOld => SyncCycleStatus.requiresReinit,
          SyncFailure.clockContradiction => SyncCycleStatus.blockedClock,
          SyncFailure.unauthenticated => SyncCycleStatus.unauthenticated,
          _ => SyncCycleStatus.failed,
        },
        failure: error,
      );
    } finally {
      _running = false;
    }
  }

  /// Distributed permanent deletion: archived only, explicit confirmation,
  /// online tombstone commitment BEFORE local cascade deletion, then resumable
  /// bounded descendant cleanup.
  Future<PermanentDeletionResult> deleteArchivedConstantPermanently({
    required String? approvedOwnerUid,
    required String operationId,
    required String constantId,
    required bool confirmed,
  }) async {
    if (!confirmed) throw SyncFailure.confirmationRequired;
    await _auth.verifySession(approvedOwnerUid);
    if (!await _store.isConstantArchived(constantId)) {
      throw SyncFailure.notArchived;
    }
    _budget.consumeRead();
    final state = await _cloud.readSyncState();
    if (state == null || state.maintenanceState != MaintenanceState.idle) {
      throw SyncFailure.maintenanceActive;
    }
    final generation = await _store.currentGeneration();
    if (generation == null || generation != state.activeGeneration) {
      throw SyncFailure.generationMismatch;
    }
    final device = await _store.deviceId();
    if (device == null) throw SyncFailure.validationFailed;
    final now = _clock.nowUtcMs();
    _budget.consumeWrite();
    final tombstone = await _cloud.commitConstantDeletion(
      generation: generation,
      operationId: operationId,
      deviceId: device,
      constantId: constantId,
      deletedAt: now,
    );
    await _store.recordTombstone(tombstone);
    await _store.applyCommittedConstantDeletion(constantId);
    _budget.consumeDelete();
    final cleaned = await _cloud.cleanupTombstonedDescendants(
      generation: generation,
      constantId: constantId,
      limit: cleanupBatchSize,
    );
    return PermanentDeletionResult(
      constantId: constantId,
      tombstoneRevision: tombstone.deletionRevision,
      cleanedDescendants: cleaned,
      cleanupComplete: cleaned < cleanupBatchSize,
    );
  }

  Future<({int pulled, int conflicts, int cursor})> _pullAll({
    required String generation,
    required int afterRevision,
    required int cloudRevision,
    required int now,
  }) async {
    var cursor = afterRevision;
    var pulled = 0;
    var conflicts = 0;
    while (true) {
      _budget.consumeRead(1);
      final page = await _cloud.pullChanges(
        generation: generation,
        afterRevision: cursor,
        limit: pullPageSize,
      );
      if (page.isEmpty) break;
      if (page.length > 1) _budget.consumeRead(page.length - 1);
      for (final change in page) {
        if (change.revision <= cursor) continue;
        final pending = await _store.pendingForEntity(
          change.entityType,
          change.entityKey,
        );
        if (pending.isNotEmpty) {
          var blocked = false;
          for (final op in pending) {
            final localPayload = jsonDecode(op.payload) as Map<String, Object?>;
            final resolution = _resolver.evaluate(
              localGeneration: op.dataGeneration ?? generation,
              activeGeneration: generation,
              entityType: op.entityType,
              entityKey: op.entityKey,
              localAction: op.operationType,
              localPayload: localPayload,
              cloudEntityType: change.entityType,
              cloudEntityKey: change.entityKey,
              cloudAction: change.operationType,
              cloudPayload: change.data,
              cloudHasTombstone: change.tombstone != null,
            );
            if (!resolution.autoResolved) {
              blocked = true;
              conflicts++;
              await _store.markConflict(
                SyncConflict(
                  operationId: op.operationId,
                  entityType: op.entityType,
                  entityKey: op.entityKey,
                  resolution: resolution,
                  cloudRevision: change.revision,
                  localPayload: localPayload,
                  cloudPayload: change.data,
                ),
              );
            }
          }
          if (blocked) {
            cursor = change.revision;
            continue;
          }
        }
        await _store.applySafeRemoteChange(
          generation: generation,
          change: change,
          now: now,
        );
        cursor = change.revision;
        pulled++;
      }
      if (page.length < pullPageSize) break;
    }
    return (pulled: pulled, conflicts: conflicts, cursor: cursor);
  }

  static String _extractConstantId(OperationRow op) {
    try {
      final decoded = jsonDecode(op.entityKey);
      if (decoded is List && decoded.isNotEmpty && decoded.first is String) {
        return decoded.first as String;
      }
    } on FormatException {
      // Fall back to the raw key when it is not a composite JSON pair.
    }
    return op.entityKey;
  }
}
