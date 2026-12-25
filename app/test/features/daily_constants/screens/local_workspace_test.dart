import 'package:app/core/database/local_database.dart';
import 'package:app/core/database/local_outbox.dart';
import 'package:app/core/localization/generated/app_localizations.dart';
import 'package:app/features/daily_constants/models/mod_measurement.dart';
import 'package:app/features/daily_constants/repositories/daily_constants_repository.dart';
import 'package:app/features/daily_constants/screens/s_local_workspace.dart';
import 'package:app/features/daily_constants/screens/s_local_history.dart';
import 'package:app/features/daily_constants/services/daily_constants_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../repositories/fixtures.dart';

void main() {
  testWidgets(
    'workspace connects history, final abstinence and derived statistics',
    (tester) async {
      final db = await LocalDatabase.open(NativeDatabase.memory());
      final repository = DailyConstantsRepository(db);
      await repository.insertConstant(
        fixture(measure: const Measurement.abstinence()),
        LocalOperation('create'),
      );
      final clock = TestClock(now + Duration.millisecondsPerDay);
      final service = DailyConstantsService(repository, clock);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: LocalWorkspace(service: service),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('History').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('2026-12-20'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('19').last);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Missed'), findsOneWidget);
      await tester.tap(find.text('Confirm abstinence'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Completed'), findsOneWidget);
      await tester.tap(find.text('Save excuse'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), ' reason ');
      await tester.tap(find.text('Save').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('Completed'), findsOneWidget);
      expect(find.textContaining('Excuse saved'), findsOneWidget);
      await tester.tap(find.text('Save excuse'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextFormField>(find.byType(TextFormField)).initialValue,
        ' reason ',
      );
      await tester.tap(find.text('Save').last);
      await tester.pumpAndSettle();
      expect((await repository.excuse(id, date))!.reason, ' reason ');
      await tester.tap(find.text('Statistics').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('100%'), findsWidgets);
      await tester.pumpWidget(const SizedBox());
      await db.close();
    },
  );
  testWidgets('rollback shows closed history but suspends edits', (
    tester,
  ) async {
    final db = await LocalDatabase.open(NativeDatabase.memory());
    final repository = DailyConstantsRepository(db);
    await repository.insertConstant(fixture(), LocalOperation('create'));
    final clock = TestClock(now);
    final service = DailyConstantsService(repository, clock);
    await service.setDailyValue(
      operationId: 'record',
      id: id,
      date: date,
      value: 3,
      unit: 'صفحة',
    );
    clock.instant = now + 2 * Duration.millisecondsPerDay;
    await service.schedule();
    clock.instant = now;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(body: LocalHistory(service: service)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Check the device clock'), findsOneWidget);
    expect(find.text('2026-12-20'), findsOneWidget);
    expect(find.textContaining('Missed'), findsOneWidget);
    expect(find.text('Record or correct'), findsNothing);
    expect(find.text('Save excuse'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await db.close();
  });
}
