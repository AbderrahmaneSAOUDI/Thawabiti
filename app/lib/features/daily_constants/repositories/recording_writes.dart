part of 'daily_constants_repository.dart';

/// Operations are serialized with their clock checkpoint and outbox entry.
extension RecordingPersistence on DailyConstantsRepository {
  Future<void> applyRecording(RecordingRequest request, Clock clock) => _guard(
    StorageFailure.write,
    () => _db.transaction(() async {
      if (request.operationId.trim().isEmpty) throw ChangeFailure.invalidInput;
      final previousOperation =
          await (_db.select(_db.syncOutbox)
                ..where((o) => o.operationId.equals(request.operationId)))
              .getSingleOrNull();
      if (previousOperation != null) {
        final payload =
            jsonDecode(previousOperation.payload) as Map<String, dynamic>;
        final metadata =
            await (_db.select(_db.syncMetadata)
                  ..where((m) => m.metadataKey.equals('current_generation')))
                .getSingleOrNull();
        final generation = metadata?.metadataValue == null
            ? null
            : jsonDecode(metadata!.metadataValue!) as String;
        final removal =
            request.action == RecordingAction.removeRecord ||
            request.action == RecordingAction.removeExcuse;
        if (previousOperation.dataGeneration != generation ||
            previousOperation.operationType != (removal ? 'delete' : 'put') ||
            previousOperation.entityKey !=
                jsonEncode([request.constantId, request.date]) ||
            payload['recordingRequestV1'] != request.identity ||
            previousOperation.entityType !=
                (request.action == RecordingAction.saveExcuse ||
                        request.action == RecordingAction.removeExcuse
                    ? 'daily_excuses'
                    : 'daily_records')) {
          throw StorageFailure.operationMismatch;
        }
        return;
      }
      final parent = await constant(request.constantId);
      if (parent == null) throw ChangeFailure.missingConstant;
      final time = await observe(clock);
      final now = time.trustedNow;
      if (now == null) throw ChangeFailure.untrustedTime;
      final schedule = ScheduleResolver(
        parent,
        await transitions(parent.id),
        time,
      );
      late final ScheduledDay day;
      try {
        day = schedule.resolveDay(request.date);
      } on ArgumentError {
        throw ChangeFailure.invalidInput;
      }
      if (!day.structurallyEligible || day.isProjection) {
        throw ChangeFailure.invalidInput;
      }
      final criteria = day.criteria!;
      final old = await record(criteria, day.date);
      final oldExcuse = await excuse(parent.id, day.date);
      if ((old != null && now < old.updatedAt) ||
          (oldExcuse != null && now < oldExcuse.updatedAt)) {
        throw ChangeFailure.untrustedTime;
      }
      final isPartialFirstDay = day.periodStart! > day.dayStart;
      final type = criteria.measurement.type;
      final recordedAt = old?.recordedAt ?? now;
      DailyRecord makeRecord({
        bool? booleanValue,
        num? numericValue,
        int? occurredAt,
        bool? violation,
        int? confirmation,
      }) => DailyRecord(
        criteria: criteria,
        logicalDate: day.date,
        recordedAt: recordedAt,
        updatedAt: now,
        booleanValue: booleanValue,
        numericValue: numericValue,
        occurredAt: occurredAt,
        violationRecorded: violation,
        abstinenceConfirmedAt: confirmation,
      );
      DailyRecord? value;
      DailyExcuse? savedExcuse;
      final removal =
          request.action == RecordingAction.removeRecord ||
          request.action == RecordingAction.removeExcuse;
      switch (request.action) {
        case RecordingAction.setValue:
        case RecordingAction.adjustValue:
          if (isPartialFirstDay &&
              type != MeasurementType.time &&
              !request.confirmAfterActivation) {
            throw ChangeFailure.confirmationRequired;
          }
          if (type == MeasurementType.boolean &&
              request.action == RecordingAction.setValue &&
              request.value is bool &&
              request.unit == null) {
            value = makeRecord(booleanValue: request.value as bool);
          } else if (type == MeasurementType.duration &&
              (request.unit == 'ms' ||
                  request.unit == 'min' ||
                  request.unit == 'h')) {
            try {
              final input = durationMilliseconds(request.value, request.unit);
              final total = request.action == RecordingAction.adjustValue
                  ? (old?.numericValue ?? 0) + input
                  : input;
              value = makeRecord(numericValue: measurementInteger(total));
            } on ArgumentError {
              throw ChangeFailure.invalidInput;
            }
          } else if (type == MeasurementType.quantity && request.unit != null) {
            try {
              final input = quantityStorageInteger(
                request.value,
                request.unit,
                criteria.measurement.unit!,
              );
              final total = request.action == RecordingAction.adjustValue
                  ? (old?.numericValue ?? 0) + input
                  : input;
              value = makeRecord(numericValue: measurementInteger(total));
            } on ArgumentError {
              throw ChangeFailure.invalidInput;
            }
          } else if ([
                MeasurementType.count,
                MeasurementType.duration,
                MeasurementType.quantity,
              ].contains(type) &&
              request.value is num &&
              request.unit == criteria.measurement.unit) {
            final input = request.value as num;
            num total = input;
            if (request.action == RecordingAction.adjustValue) {
              if (!input.isFinite ||
                  input % 1 != 0 ||
                  input.abs() > maxSafeInteger) {
                throw ChangeFailure.invalidInput;
              }
              total = (old?.numericValue ?? 0) + input;
            }
            try {
              value = makeRecord(numericValue: measurementInteger(total));
            } on ArgumentError {
              throw ChangeFailure.invalidInput;
            }
          } else if (type == MeasurementType.time &&
              request.action == RecordingAction.setValue &&
              request.value is int &&
              request.unit == null) {
            final instant = request.value as int;
            if (instant < day.periodStart! ||
                instant > now ||
                instant < day.dayStart ||
                instant >= day.dayEnd) {
              throw ChangeFailure.invalidInput;
            }
            value = makeRecord(occurredAt: instant);
          } else {
            throw ChangeFailure.invalidInput;
          }
        case RecordingAction.setViolation:
          if (type != MeasurementType.abstinence ||
              request.value is! bool ||
              request.unit != null) {
            throw ChangeFailure.invalidInput;
          }
          value = makeRecord(
            violation: request.value as bool,
            confirmation: old?.abstinenceConfirmedAt,
          );
        case RecordingAction.confirmAbstinence:
          if (type != MeasurementType.abstinence ||
              !day.isClosed ||
              request.value != null ||
              request.unit != null) {
            throw ChangeFailure.invalidInput;
          }
          value = makeRecord(
            violation: old?.violationRecorded ?? false,
            confirmation: now,
          );
        case RecordingAction.saveExcuse:
          if (request.value != null || request.unit != null) {
            throw ChangeFailure.invalidInput;
          }
          savedExcuse = DailyExcuse(
            constantId: parent.id,
            logicalDate: day.date,
            recordedAt: oldExcuse?.recordedAt ?? now,
            updatedAt: now,
            reason: request.reason,
          );
        case RecordingAction.removeRecord:
        case RecordingAction.removeExcuse:
          if (request.value != null ||
              request.unit != null ||
              request.reason != null ||
              (request.action == RecordingAction.removeRecord
                  ? old == null
                  : oldExcuse == null)) {
            throw ChangeFailure.invalidInput;
          }
      }
      final isExcuse =
          request.action == RecordingAction.saveExcuse ||
          request.action == RecordingAction.removeExcuse;
      final row = value == null ? null : recordRow(value);
      final excuseData = savedExcuse == null ? null : excuseRow(savedExcuse);
      final entity = isExcuse ? 'daily_excuses' : 'daily_records';
      final key = jsonEncode([parent.id, day.date]);
      final preceding =
          await (_db.select(_db.syncOutbox)
                ..where(
                  (o) => o.entityType.equals(entity) & o.entityKey.equals(key),
                )
                ..orderBy([(o) => OrderingTerm.desc(o.localSequence)])
                ..limit(1))
              .getSingleOrNull();
      final parentOperation =
          await (_db.select(_db.syncOutbox)
                ..where(
                  (o) =>
                      o.entityType.equals('daily_constants') &
                      o.entityKey.equals(parent.id),
                )
                ..orderBy([(o) => OrderingTerm.desc(o.localSequence)])
                ..limit(1))
              .getSingleOrNull();
      await _outbox.commit(
        operation: LocalOperation(
          request.operationId,
          dependencies: [
            if (parentOperation != null) parentOperation.operationId,
            if (preceding != null) preceding.operationId,
          ],
        ),
        entity: entity,
        key: key,
        action: removal ? 'delete' : 'put',
        createdAt: now,
        payload: {
          'recordingRequestV1': request.identity,
          if (!removal) 'fact': row?.toJson() ?? excuseData!.toJson(),
        },
        write: () async {
          if (removal && isExcuse) {
            await (_db.delete(_db.dailyExcuses)..where(
                  (e) =>
                      e.constantId.equals(parent.id) &
                      e.logicalDate.equals(day.date),
                ))
                .go();
          } else if (removal) {
            await (_db.delete(_db.dailyRecords)..where(
                  (r) =>
                      r.constantId.equals(parent.id) &
                      r.logicalDate.equals(day.date),
                ))
                .go();
          } else if (row != null) {
            await _db
                .into(_db.dailyRecords)
                .insert(
                  row,
                  onConflict: DoUpdate((_) => row.toCompanion(false)),
                );
          } else {
            await _db
                .into(_db.dailyExcuses)
                .insert(
                  excuseData!,
                  onConflict: DoUpdate((_) => excuseData.toCompanion(false)),
                );
          }
        },
      );
    }),
  );

  /// One transaction and clock reading keep displayed results and schedule aligned.
  Future<
    ({
      ScheduleSnapshot snapshot,
      Map<String, DailyEvaluation> daily,
      Map<String, WeeklyQuotaEvaluation> weekly,
    })
  >
  todayFacts(Clock clock) => _guard(
    StorageFailure.read,
    () => _db.transaction(() async {
      final reference = _ReferenceClock(clock.nowUtcMs());
      final snapshot = await refreshSchedule(reference);
      final daily = <String, DailyEvaluation>{};
      final weekly = <String, WeeklyQuotaEvaluation>{};
      final date = snapshot.time.logicalDate;
      if (date != null) {
        for (final entry in snapshot.schedules.entries) {
          final day = entry.value.resolveDay(date);
          if (!day.structurallyEligible || day.isProjection) continue;
          daily[entry.key] = await evaluateDay(entry.key, date, reference);
          if (day.belongsToQuota) {
            final result = await evaluateWeek(entry.key, date, reference);
            if (result != null) weekly[entry.key] = result;
          }
        }
      }
      return (snapshot: snapshot, daily: daily, weekly: weekly);
    }),
  );

  Future<DailyEvaluation> evaluateDay(String id, String date, Clock clock) =>
      _guard(
        StorageFailure.read,
        () => _db.transaction(() async {
          final parent = await constant(id);
          if (parent == null) throw ChangeFailure.missingConstant;
          final time = await observe(clock);
          final day = ScheduleResolver(
            parent,
            await transitions(id),
            time,
          ).resolveDay(date);
          return const CompletionEvaluator().evaluate(
            day,
            record: day.criteria == null
                ? null
                : await record(day.criteria!, date),
            excuse: await excuse(id, date),
          );
        }),
      );

  Future<WeeklyQuotaEvaluation?> evaluateWeek(
    String id,
    String date,
    Clock clock,
  ) => _guard(
    StorageFailure.read,
    () => _db.transaction(() async {
      final parent = await constant(id);
      if (parent == null) throw ChangeFailure.missingConstant;
      final instant = clock.nowUtcMs();
      final observation = TimeGuard.check(
        instant,
        previous: await checkpoint(),
      );
      if (!observation.hasContradiction &&
          LogicalCalendar.weekStart(date) > instant) {
        return null;
      }
      final time = await observe(_ReferenceClock(instant));
      final week = ScheduleResolver(
        parent,
        await transitions(id),
        time,
      ).resolveWeek(date);
      final records = <String, DailyRecord>{};
      final excuses = <String, DailyExcuse>{};
      for (final day in week.quotaDays) {
        if (day.isProjection || !day.structurallyEligible) continue;
        final fact = await record(day.criteria!, day.date);
        final excuseFact = await excuse(id, day.date);
        if (fact != null) records[day.date] = fact;
        if (excuseFact != null) excuses[day.date] = excuseFact;
      }
      return const WeeklyQuotaEvaluator().evaluate(
        week,
        records: records,
        excuses: excuses,
      );
    }),
  );
}

final class _ReferenceClock implements Clock {
  const _ReferenceClock(this.instant);
  final int instant;
  @override
  int nowUtcMs() => instant;
}
