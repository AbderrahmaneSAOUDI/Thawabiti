import 'package:app/core/localization/generated/app_localizations.dart';
import 'package:app/core/time/mod_recurrence.dart';
import 'package:app/core/time/mod_time_checkpoint.dart';
import 'package:app/core/time/time_guard.dart';
import 'package:app/features/daily_constants/models/mod_daily_constant.dart';
import 'package:app/features/daily_constants/models/mod_daily_record.dart';
import 'package:app/features/daily_constants/models/mod_measurement.dart';
import 'package:app/features/daily_constants/services/completion_evaluator.dart';
import 'package:app/features/daily_constants/services/weekly_quota_evaluator.dart';
import 'package:app/features/daily_constants/models/mod_lifecycle_transition.dart';
import 'package:app/features/daily_constants/screens/s_today_overview.dart';
import 'package:app/features/daily_constants/services/schedule_resolver.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../repositories/fixtures.dart';

DailyConstant named(DailyConstant c, String name) => DailyConstant(
  id: c.id,
  name: name,
  activationAt: c.activationAt,
  lastVersionNo: c.lastVersionNo,
  createdAt: c.createdAt,
  updatedAt: c.updatedAt,
  criteriaVersions: c.criteriaVersions,
);

Widget screen(ScheduleSnapshot snapshot, Locale locale) => MaterialApp(
  locale: locale,
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  home: Scaffold(body: TodayOverview(snapshot: snapshot)),
);

void main() {
  testWidgets(
    'groups eligible daily and weekly constants, excluding paused days',
    (tester) async {
      final time = TimeGuard.check(now);
      final day = named(fixture(), 'قراءة');
      final week = named(
        fixture(key: otherId, recurrence: Recurrence.weeklyQuota(2)),
        'رياضة',
      );
      const thirdId = '00000000-0000-4000-8000-000000000003';
      final paused = named(fixture(key: thirdId), 'موقوف');
      final snapshot = ScheduleSnapshot(time, {
        day.id: ScheduleResolver(day, [], time),
        week.id: ScheduleResolver(week, [], time),
        paused.id: ScheduleResolver(paused, [
          LifecycleTransition(
            constantId: paused.id,
            transitionNo: 1,
            targetState: LifecycleState.paused,
            occurredAt: midnight,
          ),
        ], time),
      });
      await tester.pumpWidget(screen(snapshot, const Locale('ar')));
      expect(find.text('الثوابت اليومية'), findsOneWidget);
      expect(find.text('الحصص الأسبوعية'), findsOneWidget);
      expect(find.text('قراءة'), findsOneWidget);
      expect(find.text('رياضة'), findsOneWidget);
      expect(find.text('موقوف'), findsNothing);
      expect(
        Directionality.of(tester.element(find.text('قراءة'))),
        TextDirection.rtl,
      );
      await tester.pumpWidget(screen(snapshot, const Locale('en')));
      expect(find.text('Daily constants'), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.text('قراءة'))),
        TextDirection.ltr,
      );
    },
  );

  testWidgets(
    'contradictory clock shows warning instead of current obligations',
    (tester) async {
      final time = TimeGuard.check(
        now,
        previous: TimeCheckpoint(midnight + Duration.millisecondsPerDay),
      );
      await tester.pumpWidget(
        screen(ScheduleSnapshot(time, {}), const Locale('ar')),
      );
      expect(
        find.text('تحقّق من ساعة الجهاز. توقّف تحديث اليوم مؤقتًا.'),
        findsOneWidget,
      );
      expect(find.text('الثوابت اليومية'), findsNothing);
    },
  );

  testWidgets(
    'shows domain progress above 100% and separates daily and weekly results',
    (tester) async {
      final time = TimeGuard.check(now);
      final daily = named(fixture(), 'Reading');
      final weekly = named(
        fixture(key: otherId, recurrence: Recurrence.weeklyQuota(2)),
        'Exercise',
      );
      final snapshot = ScheduleSnapshot(time, {
        daily.id: ScheduleResolver(daily, [], time),
        weekly.id: ScheduleResolver(weekly, [], time),
      });
      const result = DailyEvaluation(
        status: ObligationStatus.completed,
        isFinal: false,
        excuseEffective: false,
        abstinenceWarning: false,
        belongsToQuota: false,
        actualValue: 3,
        targetValue: 2,
        comparison: NumericComparison.atLeast,
        unit: 'pages',
        progressRatio: 1.5,
      );
      const quotaDay = DailyEvaluation(
        status: ObligationStatus.completed,
        isFinal: false,
        excuseEffective: false,
        abstinenceWarning: false,
        belongsToQuota: true,
      );
      const quota = WeeklyQuotaEvaluation(
        status: ObligationStatus.pending,
        originalQuota: 2,
        eligibleDays: 3,
        completedDays: 1,
        effectiveQuota: 2,
        isFinal: false,
      );
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(
            body: TodayOverview(
              snapshot: snapshot,
              dailyResults: {daily.id: result, weekly.id: quotaDay},
              weeklyResults: {weekly.id: quota},
            ),
          ),
        ),
      );
      expect(find.textContaining('Progress: 150%'), findsOneWidget);
      expect(
        find.textContaining('Actual / target: 3 / 2 pages (≥)'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Daily result: Completed provisionally'),
        findsNWidgets(2),
      );
      expect(find.textContaining('Weekly result: Pending'), findsOneWidget);
      expect(
        find.textContaining('Weekly progress / effective quota: 1 / 2'),
        findsOneWidget,
      );
    },
  );

  testWidgets('duration keeps its storage unit and excuses remain distinct', (
    tester,
  ) async {
    final time = TimeGuard.check(now);
    final item = named(
      fixture(measure: Measurement.duration(NumericComparison.atMost, 5000)),
      'Timer',
    );
    final snapshot = ScheduleSnapshot(time, {
      item.id: ScheduleResolver(item, [], time),
    });
    const result = DailyEvaluation(
      status: ObligationStatus.excused,
      isFinal: false,
      excuseEffective: true,
      abstinenceWarning: false,
      belongsToQuota: false,
      actualValue: 6000,
      targetValue: 5000,
      comparison: NumericComparison.atMost,
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: TodayOverview(
            snapshot: snapshot,
            dailyResults: {item.id: result},
          ),
        ),
      ),
    );
    expect(
      find.textContaining('Daily result: Excused provisionally'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Actual / target: 6,000 / 5,000 ms (≤)'),
      findsOneWidget,
    );
    expect(find.textContaining('Progress:'), findsNothing);
  });
}
