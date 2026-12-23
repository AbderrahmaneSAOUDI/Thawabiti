import 'dart:io';

import 'package:app/core/database/local_database.dart';
import 'package:app/core/database/local_outbox.dart';
import 'package:app/core/time/logical_calendar.dart';
import 'package:app/features/daily_constants/models/mod_constant_change.dart';
import 'package:app/features/daily_constants/models/mod_criteria_version.dart';
import 'package:app/features/daily_constants/models/mod_daily_constant.dart';
import 'package:app/features/daily_constants/models/mod_daily_excuse.dart';
import 'package:app/features/daily_constants/models/mod_lifecycle_transition.dart';
import 'package:app/features/daily_constants/models/mod_measurement.dart';
import 'package:app/core/time/mod_recurrence.dart';
import 'package:app/features/daily_constants/repositories/daily_constants_repository.dart';
import 'package:drift/native.dart';
import 'package:test/test.dart';

import '../services/schedule_reopen_scenario.dart';
import 'fixtures.dart';

void main() {
  test('reopen preserves schedule snapshot and zero derived writes', () async {
    final sandbox = await Directory.systemTemp.createTemp('schedule-reopen-');
    addTearDown(() => sandbox.delete(recursive: true));
    await checkScheduleReopen(sandbox);
  });

  test('consistent snapshot reads once and preserves all tables', () async {
    final db = await LocalDatabase.open(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = DailyConstantsRepository(db);
    final parent = DailyConstant(
      id: id,
      name: 'قراءة تجريبية',
      activationAt: midnight,
      lastVersionNo: 3,
      createdAt: midnight - 1,
      updatedAt: now,
      criteriaVersions: [
        CriteriaVersion(
          constantId: id,
          versionNo: 1,
          measurement: Measurement.count(
            NumericComparison.atLeast,
            1,
            unit: 'صفحة',
          ),
          recurrence: const Recurrence.daily(),
          effectiveAt: midnight,
          createdAt: midnight,
          updatedAt: now,
        ),
        CriteriaVersion(
          constantId: id,
          versionNo: 3,
          measurement: Measurement.count(
            NumericComparison.atLeast,
            2,
            unit: 'صفحة',
          ),
          recurrence: const Recurrence.daily(),
          effectiveAt: midnight + 2 * Duration.millisecondsPerDay,
          createdAt: midnight + Duration.millisecondsPerDay + 1000,
          updatedAt: midnight + Duration.millisecondsPerDay + 1000,
        ),
      ],
    );
    await repo.insertConstant(parent, LocalOperation('c1'));
    await repo.putRecord(total(parent, 5), LocalOperation('r1'));
    await repo.putExcuse(
      DailyExcuse(
        constantId: parent.id,
        logicalDate: date,
        reason: 'اختبار',
        recordedAt: now,
        updatedAt: now,
      ),
      LocalOperation('e1'),
    );
    await repo.insertTransition(
      LifecycleTransition(
        constantId: parent.id,
        transitionNo: 1,
        targetState: LifecycleState.paused,
        occurredAt: now + 1000,
      ),
      LocalOperation('t1'),
    );

    final clock = TestClock(now + 2000);
    final snapshot = await repo.refreshSchedule(clock);
    // Exactly one clock reading per refresh!
    expect(clock.readings, 1);

    final beforeOutbox = (await db.select(db.syncOutbox).get()).length;
    final beforeCheckpoint = (await repo.checkpoint())!.acceptedThrough;

    final resolver = snapshot.schedules[parent.id]!;
    expect(resolver.resolveCriteria(midnight)?.versionNo, 1);
    expect(resolver.resolveLifecycle(now + 2000), LifecycleState.paused);
    expect(resolver.resolveDay(date).structurallyEligible, isTrue);
    expect(resolver.resolveDay(date).referenceState, LifecycleState.paused);
    expect(resolver.resolveWeek(date).days, hasLength(7));
    expect(
      resolver.previewSchedule(LogicalCalendar.addDays(date, 1), 7),
      hasLength(7),
    );
    expect(snapshot.today, hasLength(1));

    // Zero writes to domain or outbox tables during derivation.
    expect((await db.select(db.dailyConstants).get()), hasLength(1));
    expect((await db.select(db.criteriaVersions).get()), hasLength(2));
    expect((await db.select(db.dailyRecords).get()), hasLength(1));
    expect((await db.select(db.dailyExcuses).get()), hasLength(1));
    expect((await db.select(db.lifecycleTransitions).get()), hasLength(1));
    expect((await db.select(db.syncOutbox).get()), hasLength(beforeOutbox));
    expect((await repo.checkpoint())!.acceptedThrough, beforeCheckpoint);
  });

  test('clock rollback suspends today while keeping closed history', () async {
    final db = await LocalDatabase.open(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = DailyConstantsRepository(db);
    await repo.insertConstant(fixture(), LocalOperation('c1'));

    final nextDay = LogicalCalendar.addDays(date, 1);
    final nextStart = LogicalCalendar.dayStart(nextDay);
    await repo.observe(TestClock(nextStart + 5000));

    final rollback = await repo.refreshSchedule(TestClock(nextStart - 1));
    expect(rollback.time.hasContradiction, isTrue);
    expect(rollback.time.trustedNow, isNull);
    expect(rollback.time.logicalDate, isNull);
    expect(rollback.today, isNull);
    expect((await repo.checkpoint())!.acceptedThrough, nextStart);

    final resolver = rollback.schedules[id]!;
    final closed = resolver.resolveDay(date);
    expect(closed.isClosed, isTrue);
    expect(closed.structurallyEligible, isTrue);
    expect(closed.referenceState, isNull);
    expect(
      () => resolver.resolveDay(nextDay),
      throwsA(ChangeFailure.untrustedTime),
    );
  });
}
