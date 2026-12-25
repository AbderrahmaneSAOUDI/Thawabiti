import 'dart:convert';

import 'package:app/core/database/local_database.dart' hide TimeCheckpoint;
import 'package:app/core/time/logical_calendar.dart';
import 'package:app/core/time/mod_time_checkpoint.dart';
import 'package:app/features/auth/services/device_init_service.dart';
import 'package:app/features/daily_constants/models/mod_lifecycle_transition.dart';
import 'package:app/features/daily_constants/repositories/daily_constants_repository.dart';
import 'package:drift/drift.dart';

import '../models/mod_sync.dart';

/// Drift/SQLite persistence layer for TRSP v1 sync infrastructure.
final class SyncStore {
  SyncStore(this._db, this._constants);

  final LocalDatabase _db;
  final DailyConstantsRepository _constants;

  static const serverTimeSkewToleranceMs = 24 * Duration.millisecondsPerHour;

  Future<MetadataRow?> _meta(String key) => (_db.select(
    _db.syncMetadata,
  )..where((m) => m.metadataKey.equals(key))).getSingleOrNull();

  Future<void> _putMeta(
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

  Future<String?> currentGeneration() async {
    final row = await _meta(DeviceInitService.generationKey);
    final raw = row?.metadataValue;
    if (raw == null) return null;
    final decoded = jsonDecode(raw);
    return decoded is String && decoded.isNotEmpty ? decoded : null;
  }

  Future<String?> deviceId() async {
    final row = await _meta(DeviceInitService.deviceKey);
    final raw = row?.metadataValue;
    if (raw == null) return null;
    final decoded = jsonDecode(raw);
    return decoded is String && decoded.isNotEmpty ? decoded : null;
  }

  Future<int> lastPulledRevision() async {
    final row = await _meta(DeviceInitService.lastPulledRevisionKey);
    return row?.remoteRevision ?? 0;
  }

  Future<void> setLastPulledRevision(int revision, int now) => _putMeta(
    DeviceInitService.lastPulledRevisionKey,
    revision,
    now,
    remoteRevision: revision,
  );

  Future<void> setMinAvailableRevision(int revision, int now) => _putMeta(
    DeviceInitService.minAvailableRevisionKey,
    revision,
    now,
    remoteRevision: revision,
  );

  Future<int?> entityRevision(
    String generation,
    String entityType,
    String entityKey,
  ) async {
    final key = jsonEncode(['entity', generation, entityType, entityKey]);
    return (await _meta(key))?.remoteRevision;
  }

  Future<void> _setEntityRevision(
    String generation,
    String entityType,
    String entityKey,
    int revision,
    int now,
  ) => _putMeta(
    jsonEncode(['entity', generation, entityType, entityKey]),
    revision,
    now,
    remoteRevision: revision,
  );

  Future<List<OperationRow>> outboxOrdered() => (_db.select(
    _db.syncOutbox,
  )..orderBy([(o) => OrderingTerm.asc(o.localSequence)])).get();

  Future<List<OperationRow>> pendingForEntity(
    String entityType,
    String entityKey,
  ) =>
      (_db.select(_db.syncOutbox)
            ..where(
              (o) =>
                  o.entityType.equals(entityType) &
                  o.entityKey.equals(entityKey) &
                  o.status.isIn(const [
                    'Pending',
                    'Sending',
                    'Retry',
                    'Conflict',
                  ]),
            )
            ..orderBy([(o) => OrderingTerm.asc(o.localSequence)]))
          .get();

  Future<void> markSending(String operationId) =>
      (_db.update(_db.syncOutbox)
            ..where((o) => o.operationId.equals(operationId)))
          .write(const SyncOutboxCompanion(status: Value('Sending')));

  Future<void> markRetry(String operationId, String errorCode) =>
      _db.transaction(() async {
        final row = await (_db.select(
          _db.syncOutbox,
        )..where((o) => o.operationId.equals(operationId))).getSingleOrNull();
        if (row == null) return;
        await (_db.update(
          _db.syncOutbox,
        )..where((o) => o.operationId.equals(operationId))).write(
          SyncOutboxCompanion(
            status: const Value('Retry'),
            attemptCount: Value(row.attemptCount + 1),
            lastError: Value(errorCode),
          ),
        );
      });

  Future<void> markConflict(SyncConflict conflict) =>
      (_db.update(
        _db.syncOutbox,
      )..where((o) => o.operationId.equals(conflict.operationId))).write(
        SyncOutboxCompanion(
          status: const Value('Conflict'),
          conflictData: Value(conflict.encode()),
          lastError: Value(conflict.resolution.kind.name),
        ),
      );

  /// Atomically removes a confirmed operation from `sync_outbox`, advances
  /// its known remote entity revision, and updates `baseRevision` on any
  /// non-conflicting same-entity dependents so sequential offline edits do not
  /// falsely conflict against this device's own preceding commit.
  Future<void> markConfirmed(CloudOperationReceipt receipt) =>
      _db.transaction(() async {
        await _setEntityRevision(
          receipt.dataGeneration,
          receipt.entityType,
          receipt.entityKey,
          receipt.cloudRevision,
          receipt.createdAt,
        );
        await (_db.delete(
          _db.syncOutbox,
        )..where((o) => o.operationId.equals(receipt.operationId))).go();
        final dependents =
            await (_db.select(_db.syncOutbox)..where(
                  (o) =>
                      o.entityType.equals(receipt.entityType) &
                      o.entityKey.equals(receipt.entityKey) &
                      o.status.isNotValue(SyncStatus.conflict.dbValue),
                ))
                .get();
        for (final dep in dependents) {
          final deps = (jsonDecode(dep.dependencies) as List<dynamic>)
              .cast<String>();
          if (deps.contains(receipt.operationId) &&
              (dep.baseRevision == null ||
                  dep.baseRevision! < receipt.cloudRevision)) {
            await (_db.update(
              _db.syncOutbox,
            )..where((o) => o.operationId.equals(dep.operationId))).write(
              SyncOutboxCompanion(baseRevision: Value(receipt.cloudRevision)),
            );
          }
        }
      });

  /// Quarantines all outbox operations belonging to a superseded generation so
  /// they are never automatically replayed after restoration.
  Future<int> quarantineStaleGeneration(
    String activeGeneration,
    int cloudRevision,
  ) => _db.transaction(() async {
    final rows = await outboxOrdered();
    var count = 0;
    for (final row in rows) {
      if (row.dataGeneration != null &&
          row.dataGeneration != activeGeneration &&
          row.status != 'Conflict') {
        await markConflict(
          SyncConflict(
            operationId: row.operationId,
            entityType: row.entityType,
            entityKey: row.entityKey,
            cloudRevision: cloudRevision,
            resolution: const ConflictResolution(
              kind: ConflictKind.staleGeneration,
              action: ConflictAction.blockStaleGeneration,
              reason: 'Operation belongs to a superseded data generation.',
            ),
            localPayload: jsonDecode(row.payload) as Map<String, Object?>,
          ),
        );
        count++;
      }
    }
    return count;
  });

  Future<void> recordTombstone(CloudTombstone tombstone) => _db
      .into(_db.syncTombstones)
      .insertOnConflictUpdate(
        TombstoneRow(
          entityType: tombstone.entityType,
          entityKey: tombstone.entityKey,
          deletionRevision: tombstone.deletionRevision,
          operationId: tombstone.operationId,
          deletedAt: tombstone.deletedAt,
          dataGeneration: tombstone.dataGeneration,
        ),
      );

  static (String, String) _splitPairKey(String raw) {
    if (raw.startsWith('[')) {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return (decoded[0] as String, decoded[1].toString());
    }
    final index = raw.indexOf('__');
    if (index <= 0 || index + 2 >= raw.length) {
      throw const FormatException('Invalid composite entity key');
    }
    return (raw.substring(0, index), raw.substring(index + 2));
  }

  Future<bool> hasConstantTombstone(
    String generation,
    String constantId,
  ) async {
    final row =
        await (_db.select(_db.syncTombstones)..where(
              (t) =>
                  t.entityType.equals('daily_constants') &
                  t.entityKey.equals(constantId) &
                  t.dataGeneration.equals(generation),
            ))
            .getSingleOrNull();
    return row != null;
  }

  /// Applies a committed remote change atomically only when no pending local
  /// mutation would be overwritten.
  Future<void> applySafeRemoteChange({
    required String generation,
    required CloudChange change,
    required int now,
  }) => _db.transaction(() async {
    if (change.tombstone != null) {
      await recordTombstone(change.tombstone!);
      if (change.entityType == 'daily_constants') {
        final existing = await _constants.constant(change.entityKey);
        if (existing != null) {
          await _constants.applyCommittedConstantDeletion(change.entityKey);
        }
      } else if (change.entityType == 'daily_records') {
        final pair = _splitPairKey(change.entityKey);
        await (_db.delete(_db.dailyRecords)..where(
              (r) =>
                  r.constantId.equals(pair.$1) & r.logicalDate.equals(pair.$2),
            ))
            .go();
      } else if (change.entityType == 'daily_excuses') {
        final pair = _splitPairKey(change.entityKey);
        await (_db.delete(_db.dailyExcuses)..where(
              (e) =>
                  e.constantId.equals(pair.$1) & e.logicalDate.equals(pair.$2),
            ))
            .go();
      } else if (change.entityType == 'criteria_versions') {
        final pair = _splitPairKey(change.entityKey);
        final versionNo = int.parse(pair.$2);
        await (_db.delete(_db.criteriaVersions)..where(
              (v) =>
                  v.constantId.equals(pair.$1) & v.versionNo.equals(versionNo),
            ))
            .go();
      }
      await _setEntityRevision(
        generation,
        change.entityType,
        change.entityKey,
        change.revision,
        now,
      );
      return;
    }

    final data = change.data;
    if (data == null) return;

    switch (change.entityType) {
      case 'daily_constants':
        final constantJson = data['constant'];
        if (constantJson is Map<String, dynamic>) {
          final incoming = ConstantRow.fromJson(constantJson);
          final existing = await (_db.select(
            _db.dailyConstants,
          )..where((c) => c.id.equals(incoming.id))).getSingleOrNull();
          final localCriteria = await (_db.select(
            _db.criteriaVersions,
          )..where((v) => v.constantId.equals(incoming.id))).get();
          // Preserve monotonic last_version_no when merging older remote
          // details against a locally scheduled criteria version.
          var safeLastVersion = incoming.lastVersionNo;
          if (existing != null && existing.lastVersionNo > safeLastVersion) {
            safeLastVersion = existing.lastVersionNo;
          }
          for (final version in localCriteria) {
            if (version.versionNo > safeLastVersion) {
              safeLastVersion = version.versionNo;
            }
          }
          await _db
              .into(_db.dailyConstants)
              .insertOnConflictUpdate(
                incoming.copyWith(lastVersionNo: safeLastVersion),
              );
        }
        final criteriaJson = data['criteria'];
        if (criteriaJson is Map<String, dynamic>) {
          await _db
              .into(_db.criteriaVersions)
              .insertOnConflictUpdate(CriteriaRow.fromJson(criteriaJson));
        }
        final criteriaList = data['criteriaList'];
        if (criteriaList is List) {
          for (final item in criteriaList) {
            if (item is Map<String, dynamic>) {
              final row = CriteriaRow.fromJson(item);
              await _db
                  .into(_db.criteriaVersions)
                  .insertOnConflictUpdate(row);
            }
          }
        }
        final constantAfterCriteria = data['constant'];
        if (constantAfterCriteria is Map<String, dynamic> &&
            criteriaList is List &&
            criteriaList.isNotEmpty) {
          final incoming = ConstantRow.fromJson(constantAfterCriteria);
          final maxRow = await (_db.select(
            _db.criteriaVersions,
          )..where((v) => v.constantId.equals(incoming.id))).get();
          final maxV = maxRow.fold<int>(
            incoming.lastVersionNo,
            (acc, r) => r.versionNo > acc ? r.versionNo : acc,
          );
          final existing = await (_db.select(
            _db.dailyConstants,
          )..where((c) => c.id.equals(incoming.id))).getSingleOrNull();
          if (existing != null && maxV > existing.lastVersionNo) {
            await (_db.update(
              _db.dailyConstants,
            )..where((c) => c.id.equals(incoming.id))).write(
              DailyConstantsCompanion(lastVersionNo: Value(maxV)),
            );
          }
        }
        final removedVersion = data['removedVersion'];
        if (removedVersion is int) {
          await (_db.delete(_db.criteriaVersions)..where(
                (v) =>
                    v.constantId.equals(change.entityKey) &
                    v.versionNo.equals(removedVersion),
              ))
              .go();
        }
      case 'criteria_versions':
        await _db
            .into(_db.criteriaVersions)
            .insertOnConflictUpdate(CriteriaRow.fromJson(data));
      case 'daily_records':
        final recordJson = data['record'] ?? data;
        if (recordJson is Map<String, dynamic>) {
          await _db
              .into(_db.dailyRecords)
              .insertOnConflictUpdate(RecordRow.fromJson(recordJson));
        }
      case 'daily_excuses':
        final excuseJson = data['excuse'] ?? data;
        if (excuseJson is Map<String, dynamic>) {
          await _db
              .into(_db.dailyExcuses)
              .insertOnConflictUpdate(ExcuseRow.fromJson(excuseJson));
        }
      case 'lifecycle_transitions':
        final transitionJson = data['transition'] ?? data;
        if (transitionJson is Map<String, dynamic>) {
          await _db
              .into(_db.lifecycleTransitions)
              .insertOnConflictUpdate(TransitionRow.fromJson(transitionJson));
        }
      case 'time_checkpoint':
        final incoming = data['acceptedThrough'] ?? data['accepted_through'];
        if (incoming is int) {
          await _advanceCheckpointMonotonic(incoming);
        }
    }
    await _setEntityRevision(
      generation,
      change.entityType,
      change.entityKey,
      change.revision,
      now,
    );
  });

  Future<void> _advanceCheckpointMonotonic(int candidateBoundary) async {
    // Validate logical midnight alignment before accepting.
    TimeCheckpoint(candidateBoundary);
    final current = await (_db.select(
      _db.timeCheckpoint,
    )..where((c) => c.id.equals(1))).getSingleOrNull();
    if (current == null || candidateBoundary > current.acceptedThrough) {
      await _db
          .into(_db.timeCheckpoint)
          .insertOnConflictUpdate(
            CheckpointRow(id: 1, acceptedThrough: candidateBoundary),
          );
    }
  }

  /// Checks whether the device's accepted boundary is plausible relative to a
  /// server-confirmed timestamp without rewriting historical records.
  Future<bool> isLocalCheckpointPlausible(int serverUtcMs) async {
    final current = await (_db.select(
      _db.timeCheckpoint,
    )..where((c) => c.id.equals(1))).getSingleOrNull();
    if (current == null) return true;
    return current.acceptedThrough <= serverUtcMs + serverTimeSkewToleranceMs;
  }

  /// Accepts a verified shared checkpoint boundary only if strictly newer and
  /// plausible relative to [serverUtcMs]. Never reopens closed periods.
  Future<void> reconcileSharedCheckpoint({
    required int sharedBoundary,
    required int serverUtcMs,
  }) async {
    if (sharedBoundary > serverUtcMs + serverTimeSkewToleranceMs) return;
    final date = LogicalCalendar.logicalDate(sharedBoundary);
    if (LogicalCalendar.dayStart(date) != sharedBoundary) return;
    await _advanceCheckpointMonotonic(sharedBoundary);
  }

  Future<bool> isConstantArchived(String constantId) async {
    final history = await _constants.transitions(constantId);
    return history.isNotEmpty &&
        history.last.targetState == LifecycleState.archived;
  }

  Future<void> applyCommittedConstantDeletion(String constantId) =>
      _constants.applyCommittedConstantDeletion(constantId);

  /// Records a new user-chosen resolution operation against the latest known
  /// cloud revision (never auto-adds differing totals).
  Future<void> replaceWithConflictResolution({
    required String resolvedOperationId,
    required String newOperationId,
    required int latestKnownRevision,
    required Map<String, Object?> newPayload,
    required int now,
  }) => _db.transaction(() async {
    final old =
        await (_db.select(_db.syncOutbox)
              ..where((o) => o.operationId.equals(resolvedOperationId)))
            .getSingleOrNull();
    if (old == null) throw SyncFailure.staleOperation;
    await (_db.delete(
      _db.syncOutbox,
    )..where((o) => o.operationId.equals(resolvedOperationId))).go();
    await _db
        .into(_db.syncOutbox)
        .insert(
          OperationRow(
            operationId: newOperationId,
            deviceId: old.deviceId,
            entityType: old.entityType,
            entityKey: old.entityKey,
            operationType: old.operationType,
            baseRevision: latestKnownRevision,
            dataGeneration: old.dataGeneration,
            // Preserve original causal position so resolving an earlier op
            // never overwrites a newer local op queued after it.
            localSequence: old.localSequence,
            payload: jsonEncode(newPayload),
            dependencies: '[]',
            status: 'Pending',
            createdAt: now,
            attemptCount: 0,
          ),
        );
  });
}
