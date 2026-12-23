import 'dart:io';

import 'package:app/core/database/local_database.dart';
import 'package:app/core/database/local_outbox.dart';
import 'package:app/core/time/logical_calendar.dart';
import 'package:app/core/time/mod_recurrence.dart';
import 'package:app/features/daily_constants/models/mod_constant_change.dart';
import 'package:app/features/daily_constants/models/mod_daily_excuse.dart';
import 'package:app/features/daily_constants/models/mod_lifecycle_transition.dart';
import 'package:app/features/daily_constants/models/mod_measurement.dart';
import 'package:app/features/daily_constants/repositories/daily_constants_repository.dart';
import 'package:app/features/daily_constants/services/daily_constants_service.dart';
import 'package:app/features/daily_constants/services/schedule_resolver.dart';
import 'package:drift/native.dart';
import 'package:test/test.dart';

import '../repositories/fixtures.dart';

Future<void> checkScheduleReopen(Directory sandbox) async {
  final file = File('${sandbox.path}/schedule-synthetic.sqlite');
  Future<LocalDatabase> open() =>
      LocalDatabase.open(NativeDatabase.createInBackground(file));

  const sat = '2026-12-19';
  const sun = '2026-12-20';
  const mon = '2026-12-21';
  const tue = '2026-12-22';
  const wed = '2026-12-23';
  const thu = '2026-12-24';
  const fri = '2026-12-25';
  const nextSat = '2026-12-26';
  final satStart = LogicalCalendar.dayStart(sat);
  final wedStart = LogicalCalendar.dayStart(wed);
  final thuStart = LogicalCalendar.dayStart(thu);
  const hour = Duration.millisecondsPerHour;

  final clock = TestClock(satStart + 1000);
  final db1 = await open();
  late final String quotaId;
  late final String timeId;
  late final String maskId;
  late final int outboxCountBeforePreview;
  late final int checkpointBeforePreview;
  late final ScheduleSnapshot snapshot1;

  try {
    final repo = DailyConstantsRepository(db1);
    final service = DailyConstantsService(repo, clock);

    // 1. SpecificDays (Sat, Mon) activating today at Sat 00:00+1s.
    final maskPreview = await service.preview(
      CreateConstant(
        'op-mask',
        'أيام محددة',
        Criteria(
          const Measurement.boolean(),
          Recurrence.specificDays(
            Recurrence.weekdayBit(DateTime.saturday) |
                Recurrence.weekdayBit(DateTime.monday),
          ),
        ),
        start: const Start.today(),
      ),
    );
    maskId = (await service.createConstant(
      maskPreview.request as CreateConstant,
      confirmed: maskPreview,
    )).id;

    // 2. TimeTarget Before 08:00, activating Sat 00:00+1s (has opportunity!).
    final timePreview = await service.preview(
      CreateConstant(
        'op-time',
        'قبل الثامنة',
        Criteria(
          Measurement.time(TimeComparison.before, 8 * 60),
          const Recurrence.daily(),
        ),
        start: const Start.today(),
      ),
    );
    timeId = (await service.createConstant(
      timePreview.request as CreateConstant,
      confirmed: timePreview,
    )).id;

    // 3. Schedule a future criteria change on timeId (effective Sun 00:00).
    await service.scheduleCriteriaChange(
      ScheduleCriteria(
        'op-time-v2',
        timeId,
        Criteria(const Measurement.boolean(), const Recurrence.daily()),
      ),
    );

    // 4. Advance clock to Wed 09:00 and create a mid-week WeeklyQuota (5).
    clock.instant = wedStart + 9 * hour;
    final quotaPreview = await service.preview(
      CreateConstant(
        'op-quota',
        'حصة أسبوعية',
        Criteria(const Measurement.boolean(), Recurrence.weeklyQuota(5)),
        start: const Start.today(),
      ),
    );
    quotaId = (await service.createConstant(
      quotaPreview.request as CreateConstant,
      confirmed: quotaPreview,
    )).id;

    // 5. Pause maskId at Wed 10:00 (after Wed started active -> protected!).
    await repo.insertTransition(
      LifecycleTransition(
        constantId: maskId,
        transitionNo: 1,
        targetState: LifecycleState.paused,
        occurredAt: wedStart + 10 * hour,
      ),
      LocalOperation('op-pause-mask'),
    );

    // 6. Resume maskId on Thu 12:00 (after Thu started paused -> ineligible!).
    clock.instant = thuStart + 12 * hour;
    await repo.insertTransition(
      LifecycleTransition(
        constantId: maskId,
        transitionNo: 2,
        targetState: LifecycleState.active,
        occurredAt: thuStart + 12 * hour,
      ),
      LocalOperation('op-resume-mask'),
    );

    // 7. Save an excuse on timeId/Sat — must NOT affect structural eligibility.
    final timeConstant = (await repo.constant(timeId))!;
    await repo.putExcuse(
      DailyExcuse(
        constantId: timeId,
        logicalDate: sat,
        reason: 'عذر اختباري',
        recordedAt: clock.instant,
        updatedAt: clock.instant,
      ),
      LocalOperation('op-excuse'),
    );
    expect(timeConstant.criteriaVersions, hasLength(2));

    // Refresh once and snapshot counts before running all read/preview queries.
    snapshot1 = await repo.refreshSchedule(clock);
    outboxCountBeforePreview = (await db1.select(db1.syncOutbox).get()).length;
    checkpointBeforePreview = snapshot1.time.checkpoint.acceptedThrough;

    final maskResolver = snapshot1.schedules[maskId]!;
    final timeResolver = snapshot1.schedules[timeId]!;
    final quotaResolver = snapshot1.schedules[quotaId]!;

    expect(maskResolver.resolveDay(sat).structurallyEligible, isTrue);
    expect(maskResolver.resolveDay(sun).reasons, {Exclusion.notScheduled});
    expect(maskResolver.resolveDay(mon).structurallyEligible, isTrue);
    expect(maskResolver.resolveDay(tue).reasons, {Exclusion.notScheduled});
    expect(maskResolver.resolveDay(thu).reasons, {
      Exclusion.notScheduled,
      Exclusion.paused,
    });

    // TimeTarget opportunity on activation day & missed deadline kept eligible.
    expect(timeResolver.resolveDay(sat).criteria?.versionNo, 1);
    expect(timeResolver.resolveDay(sat).structurallyEligible, isTrue);
    expect(timeResolver.resolveDay(sun).criteria?.versionNo, 2);
    expect(timeResolver.resolveDay(sun).structurallyEligible, isTrue);

    // Mid-week WeeklyQuota belongs to Saturday week without overlap.
    final week = quotaResolver.resolveWeek(fri);
    expect(week.saturday, sat);
    expect(week.quotaVersion?.recurrence.weeklyQuota, 5);
    expect(week.quotaDays.map((d) => d.date), [wed, thu, fri]);
    expect(week.days.where((d) => !d.belongsToQuota), hasLength(4));

    // Future preview must NOT advance checkpoint or create outbox rows.
    final preview = quotaResolver.previewSchedule(nextSat, 7);
    expect(preview, hasLength(7));
    expect(preview.every((d) => d.isProjection && !d.isClosed), isTrue);
    expect(
      (await db1.select(db1.syncOutbox).get()).length,
      outboxCountBeforePreview,
    );
    expect((await repo.checkpoint())!.acceptedThrough, checkpointBeforePreview);
  } finally {
    await db1.close();
  }

  // Reopen the exact same file and confirm identical derived results.
  final db2 = await open();
  try {
    final repo2 = DailyConstantsRepository(db2);
    final snapshot2 = await repo2.refreshSchedule(clock);
    expect(snapshot2.time.checkpoint.acceptedThrough, checkpointBeforePreview);
    expect(
      (await db2.select(db2.syncOutbox).get()).length,
      outboxCountBeforePreview,
    );
    expect(
      snapshot2.schedules[maskId]!.resolveDay(sat).structurallyEligible,
      snapshot1.schedules[maskId]!.resolveDay(sat).structurallyEligible,
    );
    expect(
      snapshot2.schedules[maskId]!.resolveDay(thu).reasons,
      snapshot1.schedules[maskId]!.resolveDay(thu).reasons,
    );
    expect(
      snapshot2.schedules[timeId]!.resolveDay(sat).criteria?.versionNo,
      snapshot1.schedules[timeId]!.resolveDay(sat).criteria?.versionNo,
    );
    expect(
      snapshot2.schedules[timeId]!.resolveDay(sun).criteria?.versionNo,
      snapshot1.schedules[timeId]!.resolveDay(sun).criteria?.versionNo,
    );
    expect(
      snapshot2.schedules[quotaId]!
          .resolveWeek(fri)
          .quotaDays
          .map((d) => d.date),
      snapshot1.schedules[quotaId]!
          .resolveWeek(fri)
          .quotaDays
          .map((d) => d.date),
    );
  } finally {
    await db2.close();
  }
}
