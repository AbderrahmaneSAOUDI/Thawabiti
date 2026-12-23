import 'dart:convert';

import 'package:uuid/uuid.dart';

import 'local_database.dart';

/// Stable request identity supplied by the caller across retries.
final class LocalOperation {
  LocalOperation(this.id, {List<String> dependencies = const []})
    : dependencies = List.unmodifiable(dependencies) {
    if (id.trim().isEmpty ||
        dependencies.contains(id) ||
        dependencies.any((id) => id.trim().isEmpty) ||
        dependencies.toSet().length != dependencies.length) {
      throw ArgumentError('Invalid operation identity or dependencies.');
    }
  }

  final String id;
  final List<String> dependencies;
}

/// Local persistence only. No transport or automatic status transitions.
final class LocalOutbox {
  LocalOutbox(this._db);
  final LocalDatabase _db;

  Future<MetadataRow?> _metadata(String key) => (_db.select(
    _db.syncMetadata,
  )..where((m) => m.metadataKey.equals(key))).getSingleOrNull();

  Future<void> _store(String key, Object value, int now) async {
    await _db
        .into(_db.syncMetadata)
        .insertOnConflictUpdate(
          MetadataRow(
            metadataKey: key,
            metadataValue: jsonEncode(value),
            updatedAt: now,
          ),
        );
  }

  Future<String> _device(int now) async {
    final existing = await _metadata('device_id');
    if (existing != null) return jsonDecode(existing.metadataValue!) as String;
    final id = const Uuid().v4();
    await _store('device_id', id, now);
    return id;
  }

  Future<int> _nextSequence(int now) async {
    final counter = await _metadata('local_sequence');
    final previous = counter == null
        ? 0
        : jsonDecode(counter.metadataValue!) as int;
    final next = previous + 1;
    await _store('local_sequence', next, now);
    return next;
  }

  /// The immutable payload is derived from the very rows passed to [write].
  /// A replay never rewrites the fact or resets a Sending/Conflict operation.
  Future<void> commit({
    required LocalOperation operation,
    required String entity,
    required String key,
    required String action,
    required Map<String, Object?> payload,
    required int createdAt,
    required Future<void> Function() write,
  }) => _db.transaction(() async {
    final body = jsonEncode(payload);
    final dependencies = jsonEncode(operation.dependencies);
    final current = await _metadata('current_generation');
    final generation = current?.metadataValue == null
        ? null
        : jsonDecode(current!.metadataValue!) as String;
    final existing = await (_db.select(
      _db.syncOutbox,
    )..where((row) => row.operationId.equals(operation.id))).getSingleOrNull();
    if (existing != null) {
      if (existing.entityType != entity ||
          existing.entityKey != key ||
          existing.operationType != action ||
          existing.dataGeneration != generation ||
          existing.payload != body ||
          existing.dependencies != dependencies) {
        throw StorageFailure.operationMismatch;
      }
      return;
    }
    final known = generation == null
        ? null
        : await _metadata(jsonEncode(['entity', generation, entity, key]));
    await write();
    final device = await _device(createdAt);
    final sequence = await _nextSequence(createdAt);
    await _db
        .into(_db.syncOutbox)
        .insert(
          OperationRow(
            operationId: operation.id,
            deviceId: device,
            entityType: entity,
            entityKey: key,
            operationType: action,
            baseRevision: known?.remoteRevision,
            dataGeneration: generation,
            localSequence: sequence,
            payload: body,
            dependencies: dependencies,
            status: 'Pending',
            createdAt: createdAt,
            attemptCount: 0,
          ),
        );
  });
}
