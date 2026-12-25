import 'package:app/core/database/local_database.dart';
import 'package:app/core/preferences/display_preferences.dart';
import 'package:app/core/theme/glass_theme.dart';
import 'package:app/features/daily_constants/repositories/daily_constants_repository.dart';
import 'package:app/features/daily_constants/services/daily_constants_service.dart';
import 'package:app/local_synthetic.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../repositories/fixtures.dart';

void main() {
  testWidgets(
    'synthetic locale, theme and glass level are immediate and survive reopening',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = DisplayPreferencesStore(
        prefs,
        'synthetic_display_preferences_v1',
      );
      final db = await LocalDatabase.open(NativeDatabase.memory());
      final service = DailyConstantsService(
        DailyConstantsRepository(db),
        TestClock(now),
      );
      await tester.pumpWidget(
        SyntheticWorkspaceApp(service: service, store: store),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('لا تُدخل بياناتك الشخصية'), findsOneWidget);
      expect(find.byType(BackdropFilter), findsWidgets);
      expect(find.text('English'), findsOneWidget);
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      expect(find.text('Today'), findsWidgets);
      expect(find.textContaining('Do not enter personal data'), findsOneWidget);
      await tester.tap(find.byTooltip('Theme'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dark').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Glass level'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reduced Glass').last);
      await tester.pumpAndSettle();
      expect(store.load().glass, GlassLevel.reduced);
      expect(
        GlassTheme.of(tester.element(find.text('Today').first)).blurSigma,
        6,
      );
      await tester.tap(find.byTooltip('Glass level'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Solid').last);
      await tester.pumpAndSettle();
      expect(find.byType(BackdropFilter), findsNothing);
      expect(store.load().language, 'en');
      expect(store.load().theme, ThemeMode.dark);
      expect(store.load().glass, GlassLevel.solid);
      expect(DisplayPreferencesStore(prefs).load().language, 'ar');
      expect(DisplayPreferencesStore(prefs).load().glass, GlassLevel.full);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        SyntheticWorkspaceApp(service: service, store: store),
      );
      await tester.pumpAndSettle();
      expect(find.text('Today'), findsWidgets);
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.dark,
      );
      expect(find.byType(BackdropFilter), findsNothing);
      expect(
        GlassTheme.of(tester.element(find.text('Today').first)).level,
        GlassLevel.solid,
      );
      await tester.pumpWidget(const SizedBox());
      await db.close();
    },
  );
}
