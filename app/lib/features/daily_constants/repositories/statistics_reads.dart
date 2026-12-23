part of 'daily_constants_repository.dart';

extension StatisticsPersistence on DailyConstantsRepository {
  /// Derives one constant's complete history within one consistent snapshot.
  Future<ConstantStatistics> statistics(String id, Clock clock) => _guard(
    StorageFailure.read,
    () => _db.transaction(() async {
      final parent = await constant(id);
      if (parent == null) throw ChangeFailure.missingConstant;
      final time = await observe(clock);
      return _statisticsFor(parent, time);
    }),
  );

  /// All extant constants share the same database snapshot and clock reading.
  Future<OverallStatistics> overallStatistics(Clock clock) => _guard(
    StorageFailure.read,
    () => _db.transaction(() async {
      final time = await observe(clock);
      if (time.trustedNow == null) throw ChangeFailure.untrustedTime;
      final results = <ConstantStatistics>[];
      for (final parent in await constants()) {
        results.add(await _statisticsFor(parent, time));
      }
      return deriveOverallStatistics(results);
    }),
  );

  Future<ConstantStatistics> _statisticsFor(
    DailyConstant parent,
    TimeGuard time,
  ) async {
    final id = parent.id;
    final now = time.trustedNow;
    if (now == null) throw ChangeFailure.untrustedTime;
    final resolver = ScheduleResolver(parent, await transitions(id), time);
    final current = parent.effectiveAt(now) ?? parent.criteriaVersions.first;
    final currentUnit = current.recurrence.type == RecurrenceType.weeklyQuota
        ? StreakUnit.week
        : StreakUnit.day;
    final items = <StatisticalObligation>[];
    var date = LogicalCalendar.logicalDate(parent.activationAt);
    while (LogicalCalendar.dayEnd(date) <= time.checkpoint.acceptedThrough) {
      final day = resolver.resolveDay(date);
      if (day.belongsToQuota) {
        items.add(
          const StatisticalObligation(
            unit: StreakUnit.week,
            status: null,
            isFinal: false,
          ),
        );
        if (LogicalCalendar.weekday(date) == DateTime.friday) {
          final week = resolver.resolveWeek(date);
          final records = <String, DailyRecord>{};
          final excuses = <String, DailyExcuse>{};
          for (final part in week.quotaDays) {
            if (!part.structurallyEligible) continue;
            final fact = await record(part.criteria!, part.date);
            final excused = await excuse(id, part.date);
            if (fact != null) records[part.date] = fact;
            if (excused != null) excuses[part.date] = excused;
          }
          final result = const WeeklyQuotaEvaluator().evaluate(
            week,
            records: records,
            excuses: excuses,
          );
          items.add(
            StatisticalObligation(
              unit: StreakUnit.week,
              status: result?.status,
              isFinal: result?.isFinal ?? false,
            ),
          );
        }
      } else {
        final result = const CompletionEvaluator().evaluate(
          day,
          record: day.criteria == null
              ? null
              : await record(day.criteria!, date),
          excuse: await excuse(id, date),
        );
        items.add(
          StatisticalObligation(
            unit: StreakUnit.day,
            status: result.status,
            isFinal: result.isFinal,
          ),
        );
      }
      date = LogicalCalendar.addDays(date, 1);
    }
    return deriveConstantStatistics(items, currentUnit: currentUnit);
  }
}
