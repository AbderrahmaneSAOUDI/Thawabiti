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

  Future<OwnerBinding?> loadBinding() => _db.transaction(() async {
    final owner = _decodeString(await _read(ownerKey));
    final device = _decodeString(await _read(deviceKey));
    final generation = _decodeString(await _read(generationKey));
    final initializedAt = _decodeInt(await _read(initializedAtKey));
    if (owner == null ||
        device == null ||
        generation == null ||
        initializedAt == null) {
      return null;
    }
    return OwnerBinding(
      ownerUid: owner,
      deviceId: device,
      currentGeneration: generation,
      initializedAt: initializedAt,
    );
  });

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
      final binding = await loadBinding();
      if (binding == null) return DeviceInitStatus.uninitialized;
      if (binding.ownerUid != approvedOwnerUid) {
        return DeviceInitStatus.ownerMismatch;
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

  /// Atomically binds this installation to [approvedOwnerUid] and [generation].
  /// Caller must verify server-side authentication and online recovery first.
  Future<OwnerBinding> bindAndInitialize({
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
    await _writeJson(initializedAtKey, now, now);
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
    return OwnerBinding(
      ownerUid: approvedOwnerUid,
      deviceId: device,
      currentGeneration: generation,
      initializedAt: now,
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
