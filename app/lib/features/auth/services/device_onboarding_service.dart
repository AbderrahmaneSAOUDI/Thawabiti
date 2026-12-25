import 'package:app/core/database/local_database.dart';
import 'package:app/core/time/clock.dart';
import 'package:app/features/backup/repositories/backup_cloud_repository.dart';
import 'package:app/features/backup/services/backup_codec.dart';
import 'package:app/features/backup/services/restore_service.dart';
import 'package:app/features/sync/models/mod_sync.dart';
import 'package:app/features/sync/repositories/cloud_repository.dart';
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
/// full initial recovery (pull or backup restore), and atomic local binding.
/// Never leaves the device marked ready before existing cloud data is loaded.
final class DeviceOnboardingService {
  const DeviceOnboardingService({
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

  Future<OnboardingOutcome> signInAndInitialize({
    required String? approvedOwnerUid,
  }) async {
    if (approvedOwnerUid == null || approvedOwnerUid.trim().isEmpty) {
      return OnboardingOutcome.unauthorized;
    }
    var bound = false;
    try {
      await _auth.signInOwner(approvedOwnerUid);
      final state = await _cloud.readSyncState();
      final now = _clock.nowUtcMs();
      if (state == null) {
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

      // Empty cloud generation can bind immediately at revision 0.
      if (state.cloudRevision == 0) {
        await _init.bindAndInitialize(
          approvedOwnerUid: approvedOwnerUid,
          generation: state.activeGeneration,
          initialRevision: 0,
          clock: _clock,
        );
        return OnboardingOutcome.ready;
      }

      // Pruned history requires restoring a verified completed cloud backup.
      var startRevision = 0;
      if (state.minAvailableRevision > 0) {
        final backupCloud = _backupCloud;
        final db = _targetDb;
        if (backupCloud == null || db == null) {
          return OnboardingOutcome.requiresBackupRecovery;
        }
        final candidates =
            (await backupCloud.listBackups())
                .where(
                  (b) =>
                      b.isRestorable &&
                      b.sourceGeneration == state.activeGeneration &&
                      b.sourceRevision >= state.minAvailableRevision,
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
        await RestoreService.validateSnapshotInMemory(snapshot);
        await RestoreService.applyValidatedSnapshot(
          db,
          snapshot,
          preserveCheckpoint: true,
        );
        startRevision = chosen.sourceRevision;
      }

      // Bind, then pull remaining changes before declaring the device ready.
      await _init.bindAndInitialize(
        approvedOwnerUid: approvedOwnerUid,
        generation: state.activeGeneration,
        initialRevision: startRevision,
        clock: _clock,
      );
      bound = true;

      final engine = _syncEngine;
      if (engine == null) {
        if (state.cloudRevision > startRevision) {
          await _init.clearInitialization();
          return OnboardingOutcome.failed;
        }
        return OnboardingOutcome.ready;
      }
      final syncResult = await engine.synchronize(
        approvedOwnerUid: approvedOwnerUid,
      );
      if (syncResult.status != SyncCycleStatus.completed &&
          syncResult.status != SyncCycleStatus.hasConflicts) {
        await _init.clearInitialization();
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
      return OnboardingOutcome.ready;
    } on OwnerAuthFailure catch (error) {
      if (bound) await _init.clearInitialization();
      return error == OwnerAuthFailure.networkUnavailable
          ? OnboardingOutcome.networkUnavailable
          : OnboardingOutcome.unauthorized;
    } on BindingFailure catch (error) {
      if (bound) await _init.clearInitialization();
      return error == BindingFailure.untrustedTime
          ? OnboardingOutcome.clockContradiction
          : OnboardingOutcome.failed;
    } on SyncFailure catch (error) {
      if (bound) await _init.clearInitialization();
      return switch (error) {
        SyncFailure.networkUnavailable => OnboardingOutcome.networkUnavailable,
        SyncFailure.maintenanceActive => OnboardingOutcome.maintenanceActive,
        SyncFailure.unauthenticated ||
        SyncFailure.permissionDenied => OnboardingOutcome.unauthorized,
        _ => OnboardingOutcome.failed,
      };
    } catch (_) {
      if (bound) await _init.clearInitialization();
      return OnboardingOutcome.failed;
    }
  }
}
