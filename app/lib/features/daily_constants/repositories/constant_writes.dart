part of 'daily_constants_repository.dart';

extension ConstantManagement on DailyConstantsRepository {
  Future<List<DailyConstant>> constants() => _guard(
    StorageFailure.read,
    () => _db.transaction(() async {
      final parents = await _db.select(_db.dailyConstants).get();
      final versions = await (_db.select(
        _db.criteriaVersions,
      )..orderBy([(v) => OrderingTerm.asc(v.versionNo)])).get();
      final histories = <String, List<CriteriaRow>>{};
      for (final row in versions) {
        (histories[row.constantId] ??= []).add(row);
      }
      return [
        for (final row in parents) constantFrom(row, histories[row.id] ?? []),
      ];
    }),
  );

  Future<ChangePreview> preview(ConstantChange request, Clock clock) => _guard(
    StorageFailure.read,
    () => _db.transaction(() async {
      final before = request.id == null ? null : await constant(request.id!);
      final previous = await checkpoint();
      final now = clock.nowUtcMs();
      if (previous != null && now < previous.acceptedThrough) {
        throw ChangeFailure.untrustedTime;
      }
      return ChangePreview.plan(request, before, now);
    }),
  );

  /// One outer transaction encloses checkpoint, domain changes and both outbox writes.
  Future<ChangeReceipt> applyChange(
    ConstantChange request,
    Clock clock, {
    ChangePreview? confirmed,
  }) => _guard(
    StorageFailure.write,
    () => _db.transaction(() async {
      final existing =
          await (_db.select(_db.syncOutbox)
                ..where((o) => o.operationId.equals(request.operationId)))
              .getSingleOrNull();
      if (existing != null) {
        final body = jsonDecode(existing.payload) as Map<String, dynamic>;
        if (existing.entityType != 'daily_constants' ||
            existing.operationType != request.action ||
            body['localRequestV1'] != request.identity) {
          throw StorageFailure.operationMismatch;
        }
        return (
          id: existing.entityKey,
          version: body['version'] as int?,
          savedAt: existing.createdAt,
          effectiveAt: body['effectiveAt'] as int?,
        );
      }
      final before = request.id == null ? null : await constant(request.id!);
      final guard = await observe(clock);
      final now = guard.trustedNow;
      if (now == null) throw ChangeFailure.untrustedTime;
      final plan = ChangePreview.plan(request, before, now);
      plan.checkConfirmation(confirmed);
      return _persist(plan);
    }),
  );

  Future<ChangeReceipt> _persist(ChangePreview plan) async {
    final request = plan.request;
    final parent = plan.before;
    final id = parent?.id ?? const Uuid().v4();
    final now = plan.now;
    final number = plan.version;
    final cancel = request is CancelCriteria;
    final at = cancel || number == null ? null : plan.effectiveAt;
    final create = request is CreateConstant ? request : null;
    final details = request is UpdateDetails ? request : null;
    String? patch(Field? field, String? old) =>
        field == null ? old : field.value;
    final row = ConstantRow(
      id: id,
      name: create?.name ?? details?.name ?? parent!.name,
      description:
          create?.description ??
          patch(details?.description, parent?.description),
      colorKey: create?.colorKey ?? patch(details?.colorKey, parent?.colorKey),
      iconKey: create?.iconKey ?? patch(details?.iconKey, parent?.iconKey),
      activationAt: number == 1 ? at! : parent!.activationAt,
      createdAt: parent?.createdAt ?? now,
      updatedAt: now,
      lastVersionNo: request is ScheduleCriteria
          ? number!
          : parent?.lastVersionNo ?? 1,
    );
    final insert = parent == null || request is ScheduleCriteria;
    final version = at == null
        ? null
        : criteriaRow(
            CriteriaVersion(
              constantId: id,
              versionNo: number!,
              measurement: plan.proposed.measurement,
              recurrence: plan.proposed.recurrence,
              effectiveAt: at,
              createdAt: insert ? now : parent.criteriaVersions.last.createdAt,
              updatedAt: now,
            ),
          );
    final previous =
        await (_db.select(_db.syncOutbox)
              ..where(
                (o) =>
                    o.entityType.equals('daily_constants') &
                    o.entityKey.equals(id),
              )
              ..orderBy([(o) => OrderingTerm.desc(o.localSequence)])
              ..limit(1))
            .getSingleOrNull();
    await _outbox.commit(
      operation: LocalOperation(
        request.operationId,
        dependencies: [if (previous != null) previous.operationId],
      ),
      entity: 'daily_constants',
      key: id,
      action: request.action,
      createdAt: now,
      payload: {
        'localRequestV1': request.identity,
        'constant': row.toJson(),
        'version': number,
        'effectiveAt': at,
        if (version != null) 'criteria': version.toJson(),
        if (cancel) 'removedVersion': number,
      },
      write: () async {
        if (parent == null) {
          await _db.into(_db.dailyConstants).insert(row);
        } else if (!await _db.update(_db.dailyConstants).replace(row)) {
          throw StorageFailure.write;
        }
        if (cancel) {
          final count =
              await (_db.delete(_db.criteriaVersions)..where(
                    (v) =>
                        v.constantId.equals(id) &
                        v.versionNo.equals(number!) &
                        v.effectiveAt.isBiggerThanValue(now),
                  ))
                  .go();
          if (count != 1) throw StorageFailure.write;
        } else if (version != null) {
          if (insert) {
            await _db.into(_db.criteriaVersions).insert(version);
          } else if (!await _db.update(_db.criteriaVersions).replace(version)) {
            throw StorageFailure.write;
          }
        }
      },
    );
    return (id: id, version: number, savedAt: now, effectiveAt: at);
  }
}
