import 'package:app/core/database/local_database.dart';
import 'package:app/core/database/local_outbox.dart';
import 'package:app/core/time/mod_recurrence.dart';
import 'package:app/features/daily_constants/models/mod_constant_change.dart';
import 'package:app/features/daily_constants/models/mod_measurement.dart';
import 'package:app/features/daily_constants/models/mod_lifecycle_transition.dart';
import 'package:app/features/daily_constants/repositories/daily_constants_repository.dart';
import 'package:app/features/daily_constants/services/daily_constants_service.dart';
import 'package:app/features/daily_constants/services/statistics.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../repositories/fixtures.dart';

void main() {
  test('closed history remains readable after clock rollback', () async {
    final db = await LocalDatabase.open(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = DailyConstantsRepository(db);
    await repo.insertConstant(fixture(), LocalOperation('history-parent'));
    final clock = TestClock(now);
    final service = DailyConstantsService(repo, clock);
    await service.setDailyValue(
      operationId: 'history-value',
      id: id,
      date: date,
      value: 2,
      unit: 'صفحة',
    );
    clock.instant = now + 2 * Duration.millisecondsPerDay;
    await service.schedule();
    clock.instant = now;
    final report = await service.measurementReport(id, date, '2026-12-22');
    expect(report.days.map((d) => d.date), [date, '2026-12-20']);
    expect(report.days.first.record!.numericValue, 2);
    expect(report.days.every((d) => d.evaluation.isFinal), isTrue);
  });
  test('statistics snapshot observes one clock for all constants', () async {
    final db = await LocalDatabase.open(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = DailyConstantsRepository(db);
    await repo.insertConstant(fixture(), LocalOperation('one'));
    await repo.insertConstant(fixture(key: otherId), LocalOperation('two'));
    final clock = TestClock(now + Duration.millisecondsPerDay);
    final service = DailyConstantsService(repo, clock);
    final values = await service.statisticsSnapshot();
    expect(clock.readings, 1);
    expect(values, hasLength(2));
    expect(values.map((e) => e.statistics.missed), [1, 1]);
  });
  test('AC11: excuse, pause and archive preserve streak; failure and correction recalculate', () async {
    final db = await LocalDatabase.open(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = DailyConstantsRepository(db);
    final clock = TestClock(now);
    final service = DailyConstantsService(repo, clock);
    await repo.insertConstant(fixture(), LocalOperation('ac11-create'));
    await service.setDailyValue(
      operationId: 'ac11-day1',
      id: id,
      date: date,
      value: 1,
      unit: 'صفحة',
    );
    clock.instant += Duration.millisecondsPerDay;
    await service.saveExcuse(
      operationId: 'ac11-excuse',
      id: id,
      date: '2026-12-20',
    );
    await service.changeLifecycle(
      operationId: 'ac11-pause',
      id: id,
      target: LifecycleState.paused,
    );
    clock.instant += Duration.millisecondsPerDay;
    await service.changeLifecycle(
      operationId: 'ac11-archive',
      id: id,
      target: LifecycleState.archived,
    );
    clock.instant += Duration.millisecondsPerDay;
    expect((await service.statistics(id)).currentStreak, 1);
    await service.changeLifecycle(
      operationId: 'ac11-resume',
      id: id,
      target: LifecycleState.active,
    );
    clock.instant += 2 * Duration.millisecondsPerDay;
    var stats = await service.statistics(id);
    expect(stats.missed, 1);
    expect(stats.currentStreak, 0);
    await service.setDailyValue(
      operationId: 'ac11-correction',
      id: id,
      date: '2026-12-23',
      value: 1,
      unit: 'صفحة',
    );
    stats = await service.statistics(id);
    expect(stats.missed, 0);
    expect(stats.completed, 2);
    expect(stats.currentStreak, 2);
  });
  test(
    'measurement report uses original dates and keeps excuses separate',
    () async {
      final db = await LocalDatabase.open(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = DailyConstantsRepository(db);
      final clock = TestClock(now + 2 * Duration.millisecondsPerDay);
      final service = DailyConstantsService(repo, clock);
      await repo.insertConstant(fixture(), LocalOperation('create-report'));
      await service.setDailyValue(
        operationId: 'report-fact',
        id: id,
        date: date,
        value: 3,
        unit: 'صفحة',
      );
      await service.saveExcuse(
        operationId: 'report-excuse',
        id: id,
        date: date,
      );
      await service.saveExcuse(
        operationId: 'report-excuse-2',
        id: id,
        date: '2026-12-20',
      );
      final report = await service.measurementReport(id, date, '2026-12-20');
      expect(report.days.map((day) => day.date), [date, '2026-12-20']);
      expect(report.days.first.criteria.measurement.unit, 'صفحة');
      expect(report.days.first.record!.numericValue, 3);
      expect(report.savedExcuses, 2);
      expect(report.effectiveExcuses, 1);
      expect(report.weeks, isEmpty);
      await service.removeDailyRecord(
        operationId: 'report-correct',
        id: id,
        date: date,
      );
      expect(
        (await service.measurementReport(id, date, date)).effectiveExcuses,
        1,
      );
    },
  );

  test('weekly report attributes one quota to its original Friday', () async {
    final db = await LocalDatabase.open(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = DailyConstantsRepository(db);
    final service = DailyConstantsService(
      repo,
      TestClock(now + 7 * Duration.millisecondsPerDay),
    );
    await repo.insertConstant(
      fixture(recurrence: Recurrence.weeklyQuota(1)),
      LocalOperation('create-report-week'),
    );
    await service.setDailyValue(
      operationId: 'report-week-fact',
      id: id,
      date: date,
      value: 1,
      unit: 'صفحة',
    );
    final report = await service.measurementReport(id, date, '2026-12-25');
    expect(report.weeks, hasLength(1));
    expect(report.weeks.single.friday, '2026-12-25');
    expect(report.weeks.single.evaluation.completedDays, 1);
    expect(report.weeks.single.evaluation.isFinal, isTrue);
    expect(
      (await service.measurementReport(id, date, '2026-12-24')).weeks,
      isEmpty,
    );
  });
  test('open weekly progress is separate from final quota results', () async {
    final db = await LocalDatabase.open(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = DailyConstantsRepository(db);
    final service = DailyConstantsService(repo, TestClock(now));
    await repo.insertConstant(
      fixture(recurrence: Recurrence.weeklyQuota(1)),
      LocalOperation('open-week'),
    );
    await service.setDailyValue(
      operationId: 'open-fact',
      id: id,
      date: date,
      value: 1,
      unit: 'صفحة',
    );
    final report = await service.measurementReport(id, date, date);
    expect(report.weeks, isEmpty);
    expect(report.currentWeek!.friday, '2026-12-25');
    expect(report.currentWeek!.evaluation.completedDays, 1);
    expect(report.currentWeek!.evaluation.isFinal, isFalse);
  });
  test(
    'overall statistics derive all constants from one clock reading',
    () async {
      final db = await LocalDatabase.open(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = DailyConstantsRepository(db);
      final clock = TestClock(now + 2 * Duration.millisecondsPerDay);
      final service = DailyConstantsService(repo, clock);
      await repo.insertConstant(fixture(), LocalOperation('create-a'));
      await repo.insertConstant(
        fixture(key: otherId),
        LocalOperation('create-b'),
      );
      await service.setDailyValue(
        operationId: 'correct-a',
        id: id,
        date: date,
        value: 1,
        unit: 'صفحة',
      );
      clock.readings = 0;
      final overall = await service.overallStatistics();
      expect(clock.readings, 1);
      expect(overall.includedConstants, 2);
      expect(overall.rate, 25);
    },
  );
  test('changing from daily to weekly starts a separate streak', () async {
    final db = await LocalDatabase.open(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = DailyConstantsRepository(db);
    final clock = TestClock(now);
    final service = DailyConstantsService(repo, clock);
    await repo.insertConstant(fixture(), LocalOperation('create'));
    await service.setDailyValue(
      operationId: 'daily',
      id: id,
      date: date,
      value: 1,
      unit: 'صفحة',
    );
    await service.scheduleCriteriaChange(
      ScheduleCriteria(
        'weekly',
        id,
        Criteria(
          Measurement.count(NumericComparison.atLeast, 1, unit: 'صفحة'),
          Recurrence.weeklyQuota(1),
        ),
      ),
    );
    clock.instant += 7 * Duration.millisecondsPerDay;
    await service.setDailyValue(
      operationId: 'week-fact',
      id: id,
      date: '2026-12-20',
      value: 1,
      unit: 'صفحة',
    );
    final stats = await service.statistics(id);
    expect(stats.completed, 2);
    expect(stats.currentUnit, StreakUnit.week);
    expect(stats.currentStreak, 1);
    expect(stats.longestDaily, 1);
    expect(stats.longestWeekly, 1);
  });
  test(
    'daily statistics follow corrected original facts after closure',
    () async {
      final db = await LocalDatabase.open(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = DailyConstantsRepository(db);
      final clock = TestClock(now + 2 * Duration.millisecondsPerDay);
      final service = DailyConstantsService(repo, clock);
      await repo.insertConstant(fixture(), LocalOperation('create'));
      var stats = await service.statistics(id);
      expect(stats.missed, 2);
      await service.setDailyValue(
        operationId: 'correct',
        id: id,
        date: date,
        value: 2,
        unit: 'صفحة',
      );
      stats = await service.statistics(id);
      expect(stats.completed, 1);
      expect(stats.missed, 1);
      expect(stats.rate, 50);
      expect(stats.currentStreak, 0);
      expect(stats.longestDaily, 1);
      await service.removeDailyRecord(
        operationId: 'remove',
        id: id,
        date: date,
      );
      expect((await service.statistics(id)).completed, 0);
    },
  );
  test('one weekly quota counts once', () async {
    final db = await LocalDatabase.open(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = DailyConstantsRepository(db);
    final clock = TestClock(now + 7 * Duration.millisecondsPerDay);
    final service = DailyConstantsService(repo, clock);
    await repo.insertConstant(
      fixture(recurrence: Recurrence.weeklyQuota(1)),
      LocalOperation('create'),
    );
    await service.setDailyValue(
      operationId: 'correct',
      id: id,
      date: date,
      value: 1,
      unit: 'صفحة',
    );
    final stats = await service.statistics(id);
    expect(stats.completed, 1);
    expect(stats.missed, 0);
    expect(stats.currentUnit, StreakUnit.week);
    expect(stats.currentStreak, 1);
  });
}
