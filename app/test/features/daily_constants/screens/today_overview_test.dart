import 'package:app/core/localization/generated/app_localizations.dart';
import 'package:app/core/time/mod_recurrence.dart';
import 'package:app/core/time/mod_time_checkpoint.dart';
import 'package:app/core/time/time_guard.dart';
import 'package:app/features/daily_constants/models/mod_daily_constant.dart';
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
}
