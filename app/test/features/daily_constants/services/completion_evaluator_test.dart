import 'package:app/core/time/logical_calendar.dart';
import 'package:app/core/time/mod_recurrence.dart';
import 'package:app/core/time/time_guard.dart';
import 'package:app/features/daily_constants/models/mod_criteria_version.dart';
import 'package:app/features/daily_constants/models/mod_daily_constant.dart';
import 'package:app/features/daily_constants/models/mod_daily_excuse.dart';
import 'package:app/features/daily_constants/models/mod_daily_record.dart';
import 'package:app/features/daily_constants/models/mod_measurement.dart';
import 'package:app/features/daily_constants/models/mod_lifecycle_transition.dart';
import 'package:app/features/daily_constants/services/completion_evaluator.dart';
import 'package:app/features/daily_constants/services/schedule_resolver.dart';
import 'package:app/features/daily_constants/services/weekly_quota_evaluator.dart';
import 'package:test/test.dart';

const id = '00000000-0000-4000-8000-000000000010';
const date = '2026-12-19';
final start = LogicalCalendar.dayStart(date);
final end = LogicalCalendar.dayEnd(date);
ScheduleResolver resolver(
  Measurement measurement,
  int now, {
  Recurrence recurrence = const Recurrence.daily(),
}) {
  final criteria = CriteriaVersion(
    constantId: id,
    versionNo: 1,
    measurement: measurement,
    recurrence: recurrence,
    effectiveAt: start,
    createdAt: start,
    updatedAt: start,
  );
  return ScheduleResolver(
    DailyConstant(
      id: id,
      name: 'test',
      activationAt: start,
      lastVersionNo: 1,
      createdAt: start,
      updatedAt: start,
      criteriaVersions: [criteria],
    ),
    const [],
    TimeGuard.check(now),
  );
}

DailyRecord numeric(ScheduledDay day, int value) => DailyRecord(
  criteria: day.criteria!,
  logicalDate: day.date,
  recordedAt: start + 1,
  updatedAt: start + 1,
  numericValue: value,
);
void main() {
  const evaluator = CompletionEvaluator();
  test(
    'absence differs from explicit zero, strict comparisons and progress',
    () {
      for (final comparison in NumericComparison.values) {
        final day = resolver(
          Measurement.count(
            comparison,
            comparison == NumericComparison.atLeast ? 1 : 0,
            unit: 'x',
          ),
          end,
        ).resolveDay(date);
        expect(evaluator.evaluate(day).status, ObligationStatus.missed);
        final result = evaluator.evaluate(day, record: numeric(day, 0));
        expect(
          result.status,
          comparison == NumericComparison.atLeast
              ? ObligationStatus.missed
              : ObligationStatus.completed,
        );
        expect(
          result.progressRatio,
          comparison == NumericComparison.atLeast ? 0 : null,
        );
      }
      final day = resolver(
        Measurement.count(NumericComparison.atLeast, 2, unit: 'x'),
        start + 100,
      ).resolveDay(date);
      final result = evaluator.evaluate(day, record: numeric(day, 3));
      expect(result.progressRatio, 1.5);
      expect(result.status, ObligationStatus.completed);
      expect(result.officialCredit, isFalse);
    },
  );
  test('completion wins over excuse, correction makes excuse effective', () {
    final day = resolver(const Measurement.boolean(), end).resolveDay(date);
    final excuse = DailyExcuse(
      constantId: id,
      logicalDate: date,
      recordedAt: start + 1,
      updatedAt: start + 1,
    );
    DailyRecord record(bool value) => DailyRecord(
      criteria: day.criteria!,
      logicalDate: date,
      recordedAt: start + 1,
      updatedAt: start + 1,
      booleanValue: value,
    );
    expect(
      evaluator.evaluate(day, record: record(true), excuse: excuse).status,
      ObligationStatus.completed,
    );
    final changed = evaluator.evaluate(
      day,
      record: record(false),
      excuse: excuse,
    );
    expect(changed.status, ObligationStatus.excused);
    expect(changed.excuseEffective, isTrue);
  });
  test('abstinence warning and confirmation with violation', () {
    final open = resolver(
      const Measurement.abstinence(),
      start + 10,
    ).resolveDay(date);
    final violation = DailyRecord(
      criteria: open.criteria!,
      logicalDate: date,
      recordedAt: start + 1,
      updatedAt: start + 1,
      violationRecorded: true,
    );
    expect(
      evaluator.evaluate(open, record: violation).abstinenceWarning,
      isTrue,
    );
    final closed = resolver(
      const Measurement.abstinence(),
      end + 1,
    ).resolveDay(date);
    final both = DailyRecord(
      criteria: closed.criteria!,
      logicalDate: date,
      recordedAt: start + 1,
      updatedAt: end + 1,
      violationRecorded: true,
      abstinenceConfirmedAt: end,
    );
    expect(
      evaluator.evaluate(closed, record: both).status,
      ObligationStatus.missed,
    );
    final confirmed = DailyRecord(
      criteria: closed.criteria!,
      logicalDate: date,
      recordedAt: end,
      updatedAt: end,
      violationRecorded: false,
      abstinenceConfirmedAt: end,
    );
    expect(
      evaluator.evaluate(closed, record: confirmed).status,
      ObligationStatus.completed,
    );
  });
  test('quota remains pending in an open week', () {
    final rec = Recurrence.weeklyQuota(3);
    final open = resolver(
      const Measurement.boolean(),
      start + 100,
      recurrence: rec,
    ).resolveWeek(date);
    final record = DailyRecord(
      criteria: open.days.first.criteria!,
      logicalDate: date,
      recordedAt: start + 1,
      updatedAt: start + 1,
      booleanValue: true,
    );
    final result = const WeeklyQuotaEvaluator().evaluate(
      open,
      records: {date: record},
    )!;
    expect(result.status, ObligationStatus.pending);
    expect(result.completedDays, 1);
    expect(result.eligibleDays, 7);
    expect(result.officialCredit, isFalse);
    final closed = resolver(
      const Measurement.boolean(),
      LogicalCalendar.weekEnd(date),
      recurrence: rec,
    ).resolveWeek(date);
    expect(
      const WeeklyQuotaEvaluator()
          .evaluate(closed, records: {date: record})!
          .status,
      ObligationStatus.missed,
    );
  });
  test('time comparisons use exact half-open minute boundaries', () {
    for (final comparison in TimeComparison.values) {
      final measurement = Measurement.time(comparison, 60);
      final target = start + 60 * 60000;
      final day = resolver(measurement, end).resolveDay(date);
      for (final offset in [-1, 0, 59999, 60000]) {
        final actual = target + offset;
        final record = DailyRecord(
          criteria: day.criteria!,
          logicalDate: date,
          recordedAt: end,
          updatedAt: end,
          occurredAt: actual,
        );
        final expected = switch (comparison) {
          TimeComparison.before => offset < 0,
          TimeComparison.at => offset >= 0 && offset < 60000,
          TimeComparison.after => offset >= 60000,
        };
        expect(
          evaluator.evaluate(day, record: record).status ==
              ObligationStatus.completed,
          expected,
          reason: '$comparison $offset',
        );
      }
    }
  });
  test('all excused quota days yield an excused week with no credit', () {
    final week = resolver(
      const Measurement.boolean(),
      LogicalCalendar.weekEnd(date),
      recurrence: Recurrence.weeklyQuota(5),
    ).resolveWeek(date);
    final excuses = <String, DailyExcuse>{};
    for (final day in week.days) {
      excuses[day.date] = DailyExcuse(
        constantId: id,
        logicalDate: day.date,
        recordedAt: day.dayStart,
        updatedAt: day.dayStart,
      );
    }
    final result = const WeeklyQuotaEvaluator().evaluate(
      week,
      excuses: excuses,
    )!;
    expect(result.eligibleDays, 0);
    expect(result.effectiveQuota, 0);
    expect(result.status, ObligationStatus.excused);
    expect(result.officialCredit, isFalse);
  });
  test('weekly original quota is reduced to eligible non-excused days', () {
    final week = resolver(
      const Measurement.boolean(),
      LogicalCalendar.weekEnd(date),
      recurrence: Recurrence.weeklyQuota(7),
    ).resolveWeek(date);
    final excuses = <String, DailyExcuse>{};
    for (final day in week.days.skip(1)) {
      excuses[day.date] = DailyExcuse(
        constantId: id,
        logicalDate: day.date,
        recordedAt: day.dayStart,
        updatedAt: day.dayStart,
      );
    }
    final first = week.days.first;
    final record = DailyRecord(
      criteria: first.criteria!,
      logicalDate: date,
      recordedAt: start + 1,
      updatedAt: start + 1,
      booleanValue: true,
    );
    final result = const WeeklyQuotaEvaluator().evaluate(
      week,
      records: {date: record},
      excuses: excuses,
    )!;
    expect(result.originalQuota, 7);
    expect(result.eligibleDays, 1);
    expect(result.effectiveQuota, 1);
    expect(result.completedDays, 1);
    expect(result.status, ObligationStatus.completed);
    expect(evaluator.evaluate(first, record: record).officialCredit, isFalse);
  });
  test('quota with no eligible days and no excuses has no result', () {
    final base = resolver(
      const Measurement.boolean(),
      LogicalCalendar.weekEnd(date),
      recurrence: Recurrence.weeklyQuota(3),
    );
    final paused = ScheduleResolver(base.constant, [
      LifecycleTransition(
        constantId: id,
        transitionNo: 1,
        targetState: LifecycleState.paused,
        occurredAt: start,
      ),
    ], TimeGuard.check(LogicalCalendar.weekEnd(date)));
    final result = const WeeklyQuotaEvaluator().evaluate(
      paused.resolveWeek(date),
    )!;
    expect(result.eligibleDays, 0);
    expect(result.status, isNull);
    expect(result.officialCredit, isFalse);
  });
  test('midweek activation uses the original week and full quota', () {
    final activation = start + 3 * Duration.millisecondsPerDay + 12000;
    final version = CriteriaVersion(
      constantId: id,
      versionNo: 1,
      measurement: const Measurement.boolean(),
      recurrence: Recurrence.weeklyQuota(6),
      effectiveAt: activation,
      createdAt: activation,
      updatedAt: activation,
    );
    final parent = DailyConstant(
      id: id,
      name: 'test',
      activationAt: activation,
      lastVersionNo: 1,
      createdAt: activation,
      updatedAt: activation,
      criteriaVersions: [version],
    );
    final week = ScheduleResolver(
      parent,
      const [],
      TimeGuard.check(LogicalCalendar.weekEnd(date)),
    ).resolveWeek(date);
    final result = const WeeklyQuotaEvaluator().evaluate(week)!;
    expect(week.saturday, date);
    expect(result.originalQuota, 6);
    expect(result.eligibleDays, 4);
    expect(result.effectiveQuota, 4);
    expect(result.status, ObligationStatus.missed);
  });
  test('weekly outcome is recomputed after a corrected synthetic fact', () {
    final week = resolver(
      const Measurement.boolean(),
      LogicalCalendar.weekEnd(date),
      recurrence: Recurrence.weeklyQuota(1),
    ).resolveWeek(date);
    final first = week.days.first;
    DailyRecord fact(bool value) => DailyRecord(
      criteria: first.criteria!,
      logicalDate: date,
      recordedAt: start + 1,
      updatedAt: start + 1,
      booleanValue: value,
    );
    const quota = WeeklyQuotaEvaluator();
    expect(
      quota.evaluate(week, records: {date: fact(true)})!.status,
      ObligationStatus.completed,
    );
    expect(
      quota.evaluate(week, records: {date: fact(false)})!.status,
      ObligationStatus.missed,
    );
  });
  test('future week has no actual quota result at the boundary', () {
    final next = LogicalCalendar.addDays(date, 7);
    final boundary = LogicalCalendar.weekStart(next);
    final before = resolver(
      const Measurement.boolean(),
      boundary - 1,
      recurrence: Recurrence.weeklyQuota(1),
    );
    expect(before.resolveWeek(next).isFuture, isTrue);
    expect(
      const WeeklyQuotaEvaluator().evaluate(before.resolveWeek(next)),
      isNull,
    );
    final at = resolver(
      const Measurement.boolean(),
      boundary,
      recurrence: Recurrence.weeklyQuota(1),
    );
    expect(at.resolveWeek(next).isFuture, isFalse);
    expect(
      const WeeklyQuotaEvaluator().evaluate(at.resolveWeek(next))!.status,
      ObligationStatus.pending,
    );
  });
}
