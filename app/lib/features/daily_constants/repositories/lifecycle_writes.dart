part of 'daily_constants_repository.dart';

extension LifecyclePersistence on DailyConstantsRepository {
  /// Applies a previously persisted, generation-scoped remote deletion marker.
  /// This is not a user-facing deletion operation: IMP-08B must first verify
  /// and persist the remote commitment. Technical tables remain untouched.
  Future<void> applyCommittedConstantDeletion(String id) => _guard(
    StorageFailure.write,
    () => _db.transaction(() async {
      final parent = await constant(id);
      if (parent == null) throw ChangeFailure.missingConstant;
      final metadata =
          await (_db.select(_db.syncMetadata)
                ..where((m) => m.metadataKey.equals('current_generation')))
              .getSingleOrNull();
      final raw = metadata?.metadataValue;
      if (raw == null) throw ChangeFailure.invalidInput;
      final generation = jsonDecode(raw);
      if (generation is! String || generation.isEmpty) {
        throw ChangeFailure.invalidInput;
      }
      final marker =
          await (_db.select(_db.syncTombstones)..where(
                (t) =>
                    t.entityType.equals('daily_constants') &
                    t.entityKey.equals(id) &
                    t.dataGeneration.equals(generation),
              ))
              .getSingleOrNull();
      if (marker == null) throw ChangeFailure.invalidInput;
      final history = await transitions(id);
      if (history.isEmpty ||
          history.last.targetState != LifecycleState.archived) {
        throw ChangeFailure.invalidInput;
      }
      final count = await (_db.delete(
        _db.dailyConstants,
      )..where((c) => c.id.equals(id))).go();
      if (count != 1) throw StorageFailure.write;
    }),
  );

  /// Applies an immediate transition together with its clock and outbox entry.
  Future<void> changeLifecycle({
    required String operationId,
    required String id,
    required LifecycleState target,
    required Clock clock,
    String? reason,
  }) => _guard(
    StorageFailure.write,
    () => _db.transaction(() async {
      if (operationId.trim().isEmpty) throw ChangeFailure.invalidInput;
      final identity = jsonEncode([id, target.name, reason]);
      final existing = await (_db.select(
        _db.syncOutbox,
      )..where((o) => o.operationId.equals(operationId))).getSingleOrNull();
      if (existing != null) {
        final body = jsonDecode(existing.payload) as Map<String, dynamic>;
        final metadata =
            await (_db.select(_db.syncMetadata)
                  ..where((m) => m.metadataKey.equals('current_generation')))
                .getSingleOrNull();
        final generation = metadata?.metadataValue == null
            ? null
            : jsonDecode(metadata!.metadataValue!) as String;
        if (existing.entityType != 'lifecycle_transitions' ||
            existing.operationType != 'insert' ||
            existing.dataGeneration != generation ||
            body['lifecycleRequestV1'] != identity) {
          throw StorageFailure.operationMismatch;
        }
        return;
      }
      final parent = await constant(id);
      if (parent == null) throw ChangeFailure.missingConstant;
      final time = await observe(clock);
      final now = time.trustedNow;
      if (now == null) throw ChangeFailure.untrustedTime;
      final history = await transitions(id);
      if (now < parent.createdAt ||
          (history.isNotEmpty && now < history.last.occurredAt)) {
        throw ChangeFailure.untrustedTime;
      }
      final current = history.isEmpty
          ? LifecycleState.active
          : history.last.targetState;
      if (current == target) throw ChangeFailure.unchanged;
      if (current == LifecycleState.archived &&
          target == LifecycleState.paused) {
        throw ChangeFailure.invalidInput;
      }
      final number =
          history.fold<int>(
            0,
            (n, e) => e.transitionNo > n ? e.transitionNo : n,
          ) +
          1;
      if (number > maxSafeInteger) throw ChangeFailure.invalidInput;
      final row = transitionRow(
        LifecycleTransition(
          constantId: id,
          transitionNo: number,
          targetState: target,
          occurredAt: now,
          reason: reason,
        ),
      );
      final parentOperation =
          await (_db.select(_db.syncOutbox)
                ..where(
                  (o) =>
                      o.entityType.equals('daily_constants') &
                      o.entityKey.equals(id),
                )
                ..orderBy([(o) => OrderingTerm.desc(o.localSequence)])
                ..limit(1))
              .getSingleOrNull();
      final previous = history.isEmpty
          ? null
          : await (_db.select(_db.syncOutbox)
                  ..where(
                    (o) =>
                        o.entityType.equals('lifecycle_transitions') &
                        o.entityKey.equals(
                          jsonEncode([id, history.last.transitionNo]),
                        ),
                  )
                  ..orderBy([(o) => OrderingTerm.desc(o.localSequence)])
                  ..limit(1))
                .getSingleOrNull();
      await _outbox.commit(
        operation: LocalOperation(
          operationId,
          dependencies: [
            if (parentOperation != null) parentOperation.operationId,
            if (previous != null) previous.operationId,
          ],
        ),
        entity: 'lifecycle_transitions',
        key: jsonEncode([id, number]),
        action: 'insert',
        createdAt: now,
        payload: {'lifecycleRequestV1': identity, 'transition': row.toJson()},
        write: () async {
          await _db.into(_db.lifecycleTransitions).insert(row);
        },
      );
    }),
  );
}
