import 'dart:convert';

import 'package:app/core/database/local_database.dart' hide TimeCheckpoint;
import 'package:app/core/time/clock.dart';
import 'package:app/core/time/mod_time_checkpoint.dart';
import 'package:app/core/time/time_guard.dart';
import 'package:uuid/uuid.dart';

import '../models/mod_owner_binding.dart';

/// Manages owner binding and device initialization inside `sync_metadata`.
/// Never assigns an owner implicitly or switches owners silently.
final class DeviceInitService {
  const DeviceInitService(this._db);
  final LocalDatabase _db;

  static const ownerKey = 'owner_uid';
  static const deviceKey = 'device_id';
  static const generationKey = 'current_generation';
  static const initializedAtKey = 'device_initialized_at';
  static const lastPulledRevisionKey = 'last_pulled_revision';
  static const minAvailableRevisionKey = 'min_available_revision';

  Future<MetadataRow?> _read(String key) => (_db.select(
    _db.syncMetadata,
  )..where((row) => row.metadataKey.equals(key))).getSingleOrNull();

  Future<void> _writeJson(
    String key,
    Object value,
    int now, {
    int? remoteRevision,
  }) => _db
      .into(_db.syncMetadata)
      .insertOnConflictUpdate(
        MetadataRow(
          metadataKey: key,
          remoteRevision: remoteRevision,
          metadataValue: jsonEncode(value),
          updatedAt: now,
        ),
      );

  static String? _decodeString(MetadataRow? row) {
    final raw = row?.metadataValue;
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      return decoded is String && decoded.trim().isNotEmpty ? decoded : null;
    } on FormatException {
      return null;
    }
  }

  static int? _decodeInt(MetadataRow? row) {
    final raw = row?.metadataValue;
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      return decoded is int ? decoded : null;
    } on FormatException {
      return null;
    }
  }

  /// Reads binding and initialization metadata without treating an incomplete
  /// onboarding attempt as ready.
  Future<
    ({
      String? ownerUid,
      String? deviceId,
      String? currentGeneration,
      int lastPulledRevision,
      int? initializedAt,
    })
  >
  loadPendingState() => _db.transaction(() async {
    final owner = _decodeString(await _read(ownerKey));
    final device = _decodeString(await _read(deviceKey));
    final generation = _decodeString(await _read(generationKey));
    final initializedAt = _decodeInt(await _read(initializedAtKey));
    final cursorRow = await _read(lastPulledRevisionKey);
    final cursor = cursorRow?.remoteRevision ?? _decodeInt(cursorRow) ?? 0;
    return (
      ownerUid: owner,
      deviceId: device,
      currentGeneration: generation,
      lastPulledRevision: cursor,
      initializedAt: initializedAt,
    );
  });

  Future<OwnerBinding?> loadBinding() async {
    final pending = await loadPendingState();
    if (pending.ownerUid == null ||
        pending.deviceId == null ||
        pending.currentGeneration == null ||
        pending.initializedAt == null) {
      return null;
    }
    return OwnerBinding(
      ownerUid: pending.ownerUid!,
      deviceId: pending.deviceId!,
      currentGeneration: pending.currentGeneration!,
      initializedAt: pending.initializedAt!,
    );
  }

  /// Fail-closed gate for production UI mounting.
  Future<DeviceInitStatus> checkGate({
    required String? approvedOwnerUid,
    required Clock clock,
  }) async {
    if (approvedOwnerUid == null ||
        approvedOwnerUid.trim().isEmpty ||
        approvedOwnerUid.trim() != approvedOwnerUid) {
      return DeviceInitStatus.uninitialized;
    }
    try {
      final pending = await loadPendingState();
      if (pending.ownerUid != null && pending.ownerUid != approvedOwnerUid) {
        return DeviceInitStatus.ownerMismatch;
      }
      if (pending.ownerUid == null ||
          pending.deviceId == null ||
          pending.currentGeneration == null ||
          pending.initializedAt == null) {
        return DeviceInitStatus.uninitialized;
      }
      final checkpoint = await (_db.select(
        _db.timeCheckpoint,
      )..where((row) => row.id.equals(1))).getSingleOrNull();
      final guard = TimeGuard.check(
        clock.nowUtcMs(),
        previous: checkpoint == null
            ? null
            : TimeCheckpoint(checkpoint.acceptedThrough),
      );
      if (guard.hasContradiction) return DeviceInitStatus.clockContradiction;
      return DeviceInitStatus.ready;
    } catch (_) {
      return DeviceInitStatus.storageUnavailable;
    }
  }

  /// Phase 1 of two-phase initialization: records owner, device ID, active
  /// generation, and recovery cursor while keeping `device_initialized_at`
  /// absent so the production workspace remains locked until sync finishes.
  Future<void> beginInitialization({
    required String approvedOwnerUid,
    required String generation,
    required int initialRevision,
    required Clock clock,
  }) => _db.transaction(() async {
    if (approvedOwnerUid.trim().isEmpty ||
        approvedOwnerUid.trim() != approvedOwnerUid) {
      throw BindingFailure.invalidOwnerUid;
    }
    if (generation.trim().isEmpty || generation.trim() != generation) {
      throw BindingFailure.invalidGeneration;
    }
    if (initialRevision < 0) {
      throw BindingFailure.invalidRevision;
    }
    final existingOwner = _decodeString(await _read(ownerKey));
    if (existingOwner != null && existingOwner != approvedOwnerUid) {
      throw BindingFailure.ownerMismatch;
    }
    final checkpoint = await (_db.select(
      _db.timeCheckpoint,
    )..where((row) => row.id.equals(1))).getSingleOrNull();
    final guard = TimeGuard.check(
      clock.nowUtcMs(),
      previous: checkpoint == null
          ? null
          : TimeCheckpoint(checkpoint.acceptedThrough),
    );
    final now = guard.trustedNow;
    if (now == null) throw BindingFailure.untrustedTime;
    final device = _decodeString(await _read(deviceKey)) ?? const Uuid().v4();
    await _writeJson(ownerKey, approvedOwnerUid, now);
    await _writeJson(deviceKey, device, now);
    await _writeJson(generationKey, generation, now);
    await (_db.delete(
      _db.syncMetadata,
    )..where((row) => row.metadataKey.equals(initializedAtKey))).go();
    await _writeJson(
      lastPulledRevisionKey,
      initialRevision,
      now,
      remoteRevision: initialRevision,
    );
    await _writeJson(
      minAvailableRevisionKey,
      initialRevision,
      now,
      remoteRevision: initialRevision,
    );
  });

  /// Phase 2 of two-phase initialization: marks this device permanently ready
  /// only after cloud recovery and initial synchronization have completed.
  Future<OwnerBinding> markInitialized({
    required String approvedOwnerUid,
    required String generation,
    required Clock clock,
  }) => _db.transaction(() async {
    final owner = _decodeString(await _read(ownerKey));
    final device = _decodeString(await _read(deviceKey));
    final currentGen = _decodeString(await _read(generationKey));
    if (owner == null || device == null || currentGen == null) {
      throw BindingFailure.notInitialized;
    }
    if (owner != approvedOwnerUid) {
      throw BindingFailure.ownerMismatch;
    }
    if (currentGen != generation) {
      throw BindingFailure.invalidGeneration;
    }
    final checkpoint = await (_db.select(
      _db.timeCheckpoint,
    )..where((row) => row.id.equals(1))).getSingleOrNull();
    final guard = TimeGuard.check(
      clock.nowUtcMs(),
      previous: checkpoint == null
          ? null
          : TimeCheckpoint(checkpoint.acceptedThrough),
    );
    final now = guard.trustedNow;
    if (now == null) throw BindingFailure.untrustedTime;
    await _writeJson(initializedAtKey, now, now);
    return OwnerBinding(
      ownerUid: owner,
      deviceId: device,
      currentGeneration: currentGen,
      initializedAt: now,
    );
  });

  /// Atomically binds and marks this installation ready when all local data
  /// is already verified (e.g. empty cloud bootstrap or external export).
  Future<OwnerBinding> bindAndInitialize({
    required String approvedOwnerUid,
    required String generation,
    required int initialRevision,
    required Clock clock,
  }) => _db.transaction(() async {
    await beginInitialization(
      approvedOwnerUid: approvedOwnerUid,
      generation: generation,
      initialRevision: initialRevision,
      clock: clock,
    );
    return markInitialized(
      approvedOwnerUid: approvedOwnerUid,
      generation: generation,
      clock: clock,
    );
  });

  /// Removes initialization binding markers while keeping `device_id` intact.
  /// Used only to roll back an incomplete onboarding attempt before readiness.
  Future<void> clearInitialization() => _db.transaction(() async {
    for (final key in const [
      ownerKey,
      generationKey,
      initializedAtKey,
      lastPulledRevisionKey,
      minAvailableRevisionKey,
    ]) {
      await (_db.delete(
        _db.syncMetadata,
      )..where((row) => row.metadataKey.equals(key))).go();
    }
  });
}
