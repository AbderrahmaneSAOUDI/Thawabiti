import 'package:app/core/database/local_database.dart';
import 'package:app/core/time/clock.dart';
import 'package:app/features/backup/repositories/backup_cloud_repository.dart';
import 'package:app/features/backup/services/backup_codec.dart';
import 'package:app/features/backup/services/restore_service.dart';
import 'package:app/features/daily_constants/repositories/daily_constants_repository.dart';
import 'package:app/features/sync/models/mod_sync.dart';
import 'package:app/features/sync/repositories/cloud_repository.dart';
import 'package:app/features/sync/repositories/sync_store.dart';
import 'package:app/features/sync/services/sync_engine.dart';
import 'package:uuid/uuid.dart';

import '../models/mod_owner_binding.dart';
import 'device_init_service.dart';
import 'owner_auth_service.dart';

enum OnboardingOutcome {
  ready,
  unauthorized,
  networkUnavailable,
  maintenanceActive,
  requiresBackupRecovery,
  clockContradiction,
  failed,
}

/// Coordinates explicit owner Google Sign-In, cloud generation bootstrap or
/// full crash-safe two-phase recovery (`beginInitialization` -> pull/restore ->
/// `markInitialized`). Never marks the device ready before cloud recovery
/// finishes and never discards pending local operations on retry.
final class DeviceOnboardingService {
  DeviceOnboardingService({
    required this._auth,
    required this._cloud,
    required this._init,
    required this._clock,
    this._syncEngine,
    this._backupCloud,
    this._targetDb,
  });

  final OwnerAuthService _auth;
  final CloudRepository _cloud;
  final DeviceInitService _init;
  final Clock _clock;
  final SyncEngine? _syncEngine;
  final BackupCloudRepository? _backupCloud;
  final LocalDatabase? _targetDb;
  Future<OnboardingOutcome>? _active;

  Future<OnboardingOutcome> signInAndInitialize({
    required String? approvedOwnerUid,
  }) {
    final running = _active;
    if (running != null) return running;
    final task = _run(approvedOwnerUid).whenComplete(() => _active = null);
    _active = task;
    return task;
  }

  Future<OnboardingOutcome> _run(String? approvedOwnerUid) async {
    if (approvedOwnerUid == null ||
        approvedOwnerUid.trim().isEmpty ||
        approvedOwnerUid.trim() != approvedOwnerUid) {
      return OnboardingOutcome.unauthorized;
    }
    try {
      await _auth.signInOwner(approvedOwnerUid);
      final pending = await _init.loadPendingState();
      if (pending.ownerUid != null && pending.ownerUid != approvedOwnerUid) {
        return OnboardingOutcome.unauthorized;
      }

      final state = await _cloud.readSyncState();
      final now = _clock.nowUtcMs();
      if (state == null) {
        if (pending.currentGeneration != null) {
          return OnboardingOutcome.failed;
        }
        final created = await _cloud.bootstrapSyncState(
          generation: 'gen-${const Uuid().v4()}',
          now: now,
        );
        await _init.bindAndInitialize(
          approvedOwnerUid: approvedOwnerUid,
          generation: created.activeGeneration,
          initialRevision: 0,
          clock: _clock,
        );
        return OnboardingOutcome.ready;
      }

      if (state.cloudSchemaVersion != cloudSchemaVersion ||
          state.syncProtocolVersion != syncProtocolVersion) {
        return OnboardingOutcome.failed;
      }
      if (state.maintenanceState != MaintenanceState.idle) {
        return OnboardingOutcome.maintenanceActive;
      }

      final resumingSameGen =
          pending.ownerUid == approvedOwnerUid &&
          pending.currentGeneration == state.activeGeneration;

      // Empty cloud generation can bind immediately at revision 0.
      if (state.cloudRevision == 0) {
        if (pending.currentGeneration != null &&
            !resumingSameGen &&
            _targetDb != null) {
          await SyncStore(
            _targetDb,
            DailyConstantsRepository(_targetDb),
          ).quarantineStaleGeneration(state.activeGeneration, 0);
        }
        await _init.bindAndInitialize(
          approvedOwnerUid: approvedOwnerUid,
          generation: state.activeGeneration,
          initialRevision: 0,
          clock: _clock,
        );
        return OnboardingOutcome.ready;
      }

      var startRevision = resumingSameGen ? pending.lastPulledRevision : 0;
      if (startRevision < state.minAvailableRevision &&
          (_backupCloud == null || _targetDb == null)) {
        return OnboardingOutcome.requiresBackupRecovery;
      }

      // Non-empty cloud state requires SyncEngine before altering local state.
      final engine = _syncEngine;
      if (engine == null) return OnboardingOutcome.failed;

      if (startRevision < state.minAvailableRevision) {
        final backupCloud = _backupCloud!;
        final db = _targetDb!;
        // Protect existing local data and pending outbox edits from overwrite.
        final pendingOps = await db.select(db.syncOutbox).get();
        final existingConstants = await db.select(db.dailyConstants).get();
        if (pendingOps.isNotEmpty ||
            (existingConstants.isNotEmpty && !resumingSameGen)) {
          return OnboardingOutcome.requiresBackupRecovery;
        }

        final candidates =
            (await backupCloud.listBackups())
                .where(
                  (b) =>
                      b.isRestorable &&
                      b.sourceGeneration == state.activeGeneration &&
                      b.sourceRevision >= state.minAvailableRevision &&
                      b.sourceRevision <= state.cloudRevision,
                )
                .toList()
              ..sort((a, b) => b.sourceRevision.compareTo(a.sourceRevision));
        if (candidates.isEmpty) {
          return OnboardingOutcome.requiresBackupRecovery;
        }
        final chosen = candidates.first;
        final chunks = await backupCloud.downloadChunks(chosen.backupId);
        final raw = await BackupCodec.reassembleChunks(chunks, chosen);
        final snapshot = BackupCodec.decodeSnapshot(raw);
        if (snapshot.sourceGeneration != chosen.sourceGeneration ||
            snapshot.sourceGeneration != state.activeGeneration ||
            snapshot.sourceRevision != chosen.sourceRevision ||
            snapshot.sourceRevision < state.minAvailableRevision ||
            snapshot.sourceRevision > state.cloudRevision) {
          return OnboardingOutcome.requiresBackupRecovery;
        }
        await RestoreService.validateSnapshotInMemory(snapshot);
        // Apply restored rows and Phase 1 staging metadata in one SQLite
        // transaction so a crash or failure cannot leave restored rows without
        // generation, owner, or recovery cursor metadata.
        await db.transaction(() async {
          await RestoreService.applyValidatedSnapshot(
            db,
            snapshot,
            preserveCheckpoint: true,
          );
          await DeviceInitService(db).beginInitialization(
            approvedOwnerUid: approvedOwnerUid,
            generation: state.activeGeneration,
            initialRevision: chosen.sourceRevision,
            clock: _clock,
          );
        });
        startRevision = chosen.sourceRevision;
        // Phase 1 metadata was already committed atomically with the snapshot.
        final committed = await _init.loadPendingState();
        if (committed.ownerUid == approvedOwnerUid &&
            committed.currentGeneration == state.activeGeneration &&
            committed.initializedAt == null) {
          startRevision = committed.lastPulledRevision;
        }
      }

      final afterRestore = await _init.loadPendingState();
      final stagedSameGen =
          afterRestore.ownerUid == approvedOwnerUid &&
          afterRestore.currentGeneration == state.activeGeneration;

      if (pending.currentGeneration != null &&
          !resumingSameGen &&
          _targetDb != null) {
        await SyncStore(
          _targetDb,
          DailyConstantsRepository(_targetDb),
        ).quarantineStaleGeneration(
          state.activeGeneration,
          state.cloudRevision,
        );
      }

      // Phase 1: persist staging metadata without setting initializedAt so a
      // crash or kill before sync finishes keeps LocalWorkspace locked.
      if (!stagedSameGen ||
          afterRestore.initializedAt != null ||
          startRevision > afterRestore.lastPulledRevision) {
        await _init.beginInitialization(
          approvedOwnerUid: approvedOwnerUid,
          generation: state.activeGeneration,
          initialRevision: startRevision,
          clock: _clock,
        );
      }

      // Phase 2: finish pulling/syncing up to cloudRevision before readiness.
      final syncResult = await engine.synchronize(
        approvedOwnerUid: approvedOwnerUid,
      );
      if (syncResult.status != SyncCycleStatus.completed &&
          syncResult.status != SyncCycleStatus.hasConflicts) {
        return switch (syncResult.status) {
          SyncCycleStatus.pausedOffline => OnboardingOutcome.networkUnavailable,
          SyncCycleStatus.pausedMaintenance =>
            OnboardingOutcome.maintenanceActive,
          SyncCycleStatus.unauthenticated => OnboardingOutcome.unauthorized,
          SyncCycleStatus.blockedClock => OnboardingOutcome.clockContradiction,
          SyncCycleStatus.requiresReinit =>
            OnboardingOutcome.requiresBackupRecovery,
          _ => OnboardingOutcome.failed,
        };
      }
      final lastRev = syncResult.lastRevision;
      if (lastRev == null || lastRev < state.cloudRevision) {
        return OnboardingOutcome.failed;
      }
      if (syncResult.serverTimePlausible == false) {
        return OnboardingOutcome.clockContradiction;
      }

      // Only reached when cloudRevision is caught up; conflicts remain durable
      // in sync_outbox so CloudBackupSettings can resolve them explicitly.
      await _init.markInitialized(
        approvedOwnerUid: approvedOwnerUid,
        generation: state.activeGeneration,
        clock: _clock,
      );
      return OnboardingOutcome.ready;
    } on OwnerAuthFailure catch (error) {
      return error == OwnerAuthFailure.networkUnavailable
          ? OnboardingOutcome.networkUnavailable
          : OnboardingOutcome.unauthorized;
    } on BindingFailure catch (error) {
      return error == BindingFailure.untrustedTime
          ? OnboardingOutcome.clockContradiction
          : OnboardingOutcome.failed;
    } on SyncFailure catch (error) {
      return switch (error) {
        SyncFailure.networkUnavailable => OnboardingOutcome.networkUnavailable,
        SyncFailure.maintenanceActive => OnboardingOutcome.maintenanceActive,
        SyncFailure.unauthenticated ||
        SyncFailure.permissionDenied => OnboardingOutcome.unauthorized,
        _ => OnboardingOutcome.failed,
      };
    } catch (_) {
      return OnboardingOutcome.failed;
    }
  }
}
