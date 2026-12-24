import 'package:app/core/localization/generated/app_localizations.dart';
import 'package:app/core/preferences/display_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/core/time/time_guard.dart';
import 'package:app/core/time/mod_time_checkpoint.dart';
import 'package:app/features/daily_constants/models/mod_lifecycle_transition.dart';
import 'package:app/features/daily_constants/screens/s_local_preview_shell.dart';
import 'package:app/features/daily_constants/services/schedule_resolver.dart';
import 'package:app/local_ui_preview.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../repositories/fixtures.dart';

void main() {
  testWidgets('constant lifecycle is resolved only with trusted time', (
    tester,
  ) async {
    final sample = fixture();
    Widget build(TimeGuard time) => MaterialApp(
      locale: const Locale('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: LocalPreviewShell(
        snapshot: ScheduleSnapshot(time, {
          sample.id: ScheduleResolver(sample, [
            LifecycleTransition(
              constantId: sample.id,
              transitionNo: 1,
              targetState: LifecycleState.paused,
              occurredAt: midnight,
            ),
          ], time),
        }),
      ),
    );
    await tester.pumpWidget(build(TimeGuard.check(now)));
    await tester.tap(find.text('Constants').last);
    await tester.pumpAndSettle();
    expect(find.text('Paused'), findsOneWidget);
    await tester.pumpWidget(
      build(
        TimeGuard.check(
          now,
          previous: TimeCheckpoint(midnight + Duration.millisecondsPerDay),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Paused'), findsNothing);
    expect(
      find.text('Status unavailable while the clock is inconsistent.'),
      findsOneWidget,
    );
  });

  testWidgets('synthetic preview navigates four sections without writing', (
    tester,
  ) async {
    final time = TimeGuard.check(now);
    final sample = fixture();
    final snapshot = ScheduleSnapshot(time, {
      sample.id: ScheduleResolver(sample, [], time),
    });
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: LocalPreviewShell(snapshot: snapshot),
      ),
    );
    expect(find.text('معاينة ببيانات تجريبية فقط'), findsOneWidget);
    expect(find.text('قراءة تجريبية'), findsOneWidget);
    await tester.tap(find.text('الثوابت').last);
    await tester.pumpAndSettle();
    expect(find.text('قراءة تجريبية'), findsOneWidget);
    await tester.tap(find.text('السجل').last);
    await tester.pumpAndSettle();
    expect(find.text('هذه الصفحة قيد التنفيذ.'), findsOneWidget);
    await tester.tap(find.text('الإحصائيات').last);
    await tester.pumpAndSettle();
    expect(find.text('لا توجد ثوابت لعرض إحصاءاتها.'), findsOneWidget);
  });

  testWidgets(
    'Arabic preview remains usable with large text on a narrow viewport',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final time = TimeGuard.check(now);
      final sample = fixture();
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: LocalPreviewShell(
            snapshot: ScheduleSnapshot(time, {
              sample.id: ScheduleResolver(sample, [], time),
            }),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        Directionality.of(tester.element(find.text('الثوابت اليومية'))),
        TextDirection.rtl,
      );
    },
  );

  testWidgets('preview language control switches direction immediately', (
    tester,
  ) async {
    final time = TimeGuard.check(now);
    final sample = fixture();
    await tester.pumpWidget(
      SyntheticPreviewApp(
        snapshot: ScheduleSnapshot(time, {
          sample.id: ScheduleResolver(sample, [], time),
        }),
      ),
    );
    expect(find.text('الثوابت اليومية'), findsOneWidget);
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Daily constants'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('Daily constants'))),
      TextDirection.ltr,
    );
  });

  testWidgets('language and theme restore in the preview', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = DisplayPreferencesStore(
      await SharedPreferences.getInstance(),
    );
    final time = TimeGuard.check(now);
    final sample = fixture();
    final snapshot = ScheduleSnapshot(time, {
      sample.id: ScheduleResolver(sample, [], time),
    });
    await tester.pumpWidget(
      SyntheticPreviewApp(snapshot: snapshot, store: store),
    );
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Theme'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark').last);
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.text('Daily constants'))).brightness,
      Brightness.dark,
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      SyntheticPreviewApp(snapshot: snapshot, store: store),
    );
    await tester.pumpAndSettle();
    expect(find.text('Daily constants'), findsOneWidget);
    expect(
      Theme.of(tester.element(find.text('Daily constants'))).brightness,
      Brightness.dark,
    );
  });

  testWidgets('preview controls fit narrow layout at large text size', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final time = TimeGuard.check(now);
    final sample = fixture();
    await tester.pumpWidget(
      SyntheticPreviewApp(
        snapshot: ScheduleSnapshot(time, {
          sample.id: ScheduleResolver(sample, [], time),
        }),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
