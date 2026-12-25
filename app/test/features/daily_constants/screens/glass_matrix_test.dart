import 'package:app/core/database/local_database.dart';
import 'package:app/core/database/local_outbox.dart';
import 'package:app/core/preferences/display_preferences.dart';
import 'package:app/core/theme/glass_theme.dart';
import 'package:app/core/time/time_guard.dart';
import 'package:app/features/daily_constants/repositories/daily_constants_repository.dart';
import 'package:app/features/daily_constants/services/daily_constants_service.dart';
import 'package:app/features/daily_constants/services/schedule_resolver.dart';
import 'package:app/local_synthetic.dart';
import 'package:app/local_ui_preview.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../repositories/fixtures.dart';

void main() {
  test('GlassTheme interpolates cleanly between levels', () {
    final full = GlassTheme.from(
      brightness: Brightness.light,
      level: GlassLevel.full,
    );
    final solid = GlassTheme.from(
      brightness: Brightness.dark,
      level: GlassLevel.solid,
    );
    final mid = full.lerp(solid, 0.5);
    expect(mid.blurSigma, 8);
    expect(mid.level, GlassLevel.solid);
    expect(full.copyWith(blurSigma: 10).blurSigma, 10);
  });

  testWidgets(
    'supports all 12 language, theme and glass combinations without changing domain data',
    (tester) async {
      final db = await LocalDatabase.open(NativeDatabase.memory());
      final repository = DailyConstantsRepository(db);
      final sample = fixture();
      await repository.insertConstant(sample, LocalOperation('create'));
      final service = DailyConstantsService(repository, TestClock(now));
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = DisplayPreferencesStore(
        prefs,
        'synthetic_display_preferences_v1',
      );

      for (final lang in ['ar', 'en']) {
        for (final mode in [ThemeMode.light, ThemeMode.dark]) {
          for (final level in GlassLevel.values) {
            await store.save(
              DisplayPreferences(language: lang, theme: mode, glass: level),
            );
            await tester.pumpWidget(
              SyntheticWorkspaceApp(
                key: ValueKey('$lang-${mode.name}-${level.name}'),
                service: service,
                store: store,
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            final title = find.text(lang == 'ar' ? 'ثوابتي' : 'Thawabiti');
            final ctx = tester.element(title);
            expect(
              Directionality.of(ctx),
              lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
            );
            expect(
              Theme.of(ctx).brightness,
              mode == ThemeMode.dark ? Brightness.dark : Brightness.light,
            );
            expect(
              Theme.of(ctx).textTheme.bodyMedium?.fontFamily,
              lang == 'ar' ? 'NotoSansArabic' : 'NotoSans',
            );
            final glass = GlassTheme.of(ctx);
            expect(glass.level, level);
            expect(glass.blurSigma, switch (level) {
              GlassLevel.full => 16,
              GlassLevel.reduced => 6,
              GlassLevel.solid => 0,
            });
            if (level == GlassLevel.solid) {
              expect(find.byType(BackdropFilter), findsNothing);
            } else {
              expect(find.byType(BackdropFilter), findsWidgets);
            }
            for (final tab
                in (lang == 'ar'
                    ? ['الثوابت', 'السجل', 'الإحصائيات', 'اليوم']
                    : ['Constants', 'History', 'Statistics', 'Today'])) {
              await tester.tap(find.text(tab).last);
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull);
            }
            final saved = (await repository.constants()).single;
            expect(saved.id, sample.id);
            expect(saved.name, sample.name);
            expect(saved.iconKey, sample.iconKey);
            expect(saved.colorKey, sample.colorKey);
          }
        }
      }
      await tester.pumpWidget(const SizedBox());
      await db.close();
    },
  );

  testWidgets('system theme follows platform brightness in both directions', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final store = DisplayPreferencesStore(
      await SharedPreferences.getInstance(),
    );
    final time = TimeGuard.check(now);
    final sample = fixture();
    final snapshot = ScheduleSnapshot(time, {
      sample.id: ScheduleResolver(sample, [], time),
    });
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpWidget(
      SyntheticPreviewApp(snapshot: snapshot, store: store),
    );
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.text('ثوابتي'))).brightness,
      Brightness.dark,
    );
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.text('ثوابتي'))).brightness,
      Brightness.light,
    );
  });

  testWidgets(
    'Arabic and English glass layouts fit narrow viewport with large text',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final db = await LocalDatabase.open(NativeDatabase.memory());
      final repository = DailyConstantsRepository(db);
      await repository.insertConstant(fixture(), LocalOperation('create'));
      final service = DailyConstantsService(repository, TestClock(now));
      SharedPreferences.setMockInitialValues({});
      final store = DisplayPreferencesStore(
        await SharedPreferences.getInstance(),
        'synthetic_display_preferences_v1',
      );
      for (final lang in ['ar', 'en']) {
        for (final level in GlassLevel.values) {
          await store.save(
            DisplayPreferences(
              language: lang,
              theme: ThemeMode.light,
              glass: level,
            ),
          );
          await tester.pumpWidget(
            SyntheticWorkspaceApp(
              key: ValueKey('narrow-$lang-${level.name}'),
              service: service,
              store: store,
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text('قراءة تجريبية'), findsOneWidget);
        }
      }
      await tester.pumpWidget(const SizedBox());
      await db.close();
    },
  );
}
