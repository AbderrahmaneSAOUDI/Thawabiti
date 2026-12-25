import 'package:app/core/time/clock.dart';
import 'package:app/features/sync/models/mod_sync.dart';
import 'package:app/features/sync/repositories/cloud_repository.dart';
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
/// safe cursor recovery, and atomic local binding.
final class DeviceOnboardingService {
  const DeviceOnboardingService({
    required this._auth,
    required this._cloud,
    required this._init,
    required this._clock,
  });

  final OwnerAuthService _auth;
  final CloudRepository _cloud;
  final DeviceInitService _init;
  final Clock _clock;

  Future<OnboardingOutcome> signInAndInitialize({
    required String? approvedOwnerUid,
  }) async {
    if (approvedOwnerUid == null || approvedOwnerUid.trim().isEmpty) {
      return OnboardingOutcome.unauthorized;
    }
    try {
      await _auth.signInOwner(approvedOwnerUid);
      final state = await _cloud.readSyncState();
      final now = _clock.nowUtcMs();
      final SyncStateSnapshot target;
      if (state == null) {
        target = await _cloud.bootstrapSyncState(
          generation: 'gen-${const Uuid().v4()}',
          now: now,
        );
      } else {
        if (state.cloudSchemaVersion != cloudSchemaVersion ||
            state.syncProtocolVersion != syncProtocolVersion) {
          return OnboardingOutcome.failed;
        }
        if (state.maintenanceState != MaintenanceState.idle) {
          return OnboardingOutcome.maintenanceActive;
        }
        if (state.minAvailableRevision > 0) {
          return OnboardingOutcome.requiresBackupRecovery;
        }
        target = state;
      }
      await _init.bindAndInitialize(
        approvedOwnerUid: approvedOwnerUid,
        generation: target.activeGeneration,
        initialRevision: 0,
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
