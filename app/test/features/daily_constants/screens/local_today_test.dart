import 'package:app/core/database/local_database.dart';
import 'package:app/core/database/local_outbox.dart';
import 'package:app/core/localization/generated/app_localizations.dart';
import 'package:app/features/daily_constants/repositories/daily_constants_repository.dart';
import 'package:app/features/daily_constants/models/mod_measurement.dart';
import 'package:app/features/daily_constants/screens/s_local_today.dart';
import 'package:app/features/daily_constants/services/daily_constants_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../repositories/fixtures.dart';

void main() {
  testWidgets('today reads stored facts without treating absence as zero', (
    tester,
  ) async {
    final db = await LocalDatabase.open(NativeDatabase.memory());
    final repository = DailyConstantsRepository(db);
    await repository.insertConstant(fixture(), LocalOperation('create'));
    final service = DailyConstantsService(repository, TestClock(now));
    Widget screen(Key key) => MaterialApp(
      locale: const Locale('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Scaffold(
        body: LocalToday(key: key, service: service),
      ),
    );
    await tester.pumpWidget(screen(const ValueKey(1)));
    await tester.pumpAndSettle();
    expect(find.textContaining('Pending'), findsOneWidget);
    expect(find.textContaining('Actual / target'), findsNothing);
    await service.setDailyValue(
      operationId: 'set',
      id: id,
      date: date,
      value: 2,
      unit: 'صفحة',
    );
    await tester.pumpWidget(screen(const ValueKey(2)));
    await tester.pumpAndSettle();
    expect(find.textContaining('Completed provisionally'), findsOneWidget);
    expect(find.textContaining('Actual / target: 2 / 1'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await db.close();
  });
  testWidgets('records Boolean and refreshes after SQLite commits', (
    tester,
  ) async {
    final db = await LocalDatabase.open(NativeDatabase.memory());
    final repository = DailyConstantsRepository(db);
    await repository.insertConstant(
      fixture(measure: const Measurement.boolean()),
      LocalOperation('create'),
    );
    final service = DailyConstantsService(repository, TestClock(now));
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(body: LocalToday(service: service)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('قراءة تجريبية'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yes'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Completed provisionally'), findsNothing);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Completed provisionally'), findsOneWidget);
    expect((await db.select(db.dailyRecords).get()).single.actualValue, 1);
    await tester.pumpWidget(const SizedBox());
    await db.close();
  });
  testWidgets('failed Boolean save retains selection and retries safely', (
    tester,
  ) async {
    final db = await LocalDatabase.open(NativeDatabase.memory());
    final repository = DailyConstantsRepository(db);
    await repository.insertConstant(
      fixture(measure: const Measurement.boolean()),
      LocalOperation('create'),
    );
    final service = DailyConstantsService(repository, TestClock(now));
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(body: LocalToday(service: service)),
      ),
    );
    await tester.pumpAndSettle();
    await db.customStatement(
      "CREATE TEMP TRIGGER reject_record_outbox BEFORE INSERT ON sync_outbox WHEN NEW.entity_type = 'daily_records' BEGIN SELECT RAISE(ABORT, 'synthetic'); END",
    );
    await tester.tap(find.text('قراءة تجريبية'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Record result'), findsOneWidget);
    expect(await db.select(db.dailyRecords).get(), isEmpty);
    expect(
      tester.widget<RadioGroup<bool>>(find.byType(RadioGroup<bool>)).groupValue,
      isTrue,
    );
    await db.customStatement('DROP TRIGGER reject_record_outbox');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Completed provisionally'), findsOneWidget);
    expect(await db.select(db.dailyRecords).get(), hasLength(1));
    await tester.pumpWidget(const SizedBox());
    await db.close();
  });
  testWidgets('records exact totals for count duration and quantity', (
    tester,
  ) async {
    for (final measurement in [
      Measurement.count(NumericComparison.atLeast, 1, unit: 'pages'),
      Measurement.duration(NumericComparison.atLeast, 1),
      Measurement.quantity(NumericComparison.atLeast, 1, unit: 'mL'),
    ]) {
      final db = await LocalDatabase.open(NativeDatabase.memory());
      final repository = DailyConstantsRepository(db);
      await repository.insertConstant(
        fixture(measure: measurement),
        LocalOperation('create'),
      );
      final service = DailyConstantsService(repository, TestClock(now));
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(body: LocalToday(service: service)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('قراءة تجريبية'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '-1');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(await db.select(db.dailyRecords).get(), isEmpty);
      await tester.enterText(find.byType(TextField), '١٢٣');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect((await db.select(db.dailyRecords).get()).single.actualValue, 123);
      expect(find.textContaining('Actual / target: 123 / 1'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await db.close();
    }
  });
  testWidgets(
    'records and corrects abstinence violation without confirming success',
    (tester) async {
      final db = await LocalDatabase.open(NativeDatabase.memory());
      final repository = DailyConstantsRepository(db);
      await repository.insertConstant(
        fixture(measure: const Measurement.abstinence()),
        LocalOperation('create'),
      );
      final service = DailyConstantsService(repository, TestClock(now));
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(body: LocalToday(service: service)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('قراءة تجريبية'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('A violation occurred'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('A violation was recorded today.'),
        findsOneWidget,
      );
      expect(find.textContaining('Pending'), findsOneWidget);
      await tester.tap(find.text('قراءة تجريبية'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Correct an incorrectly recorded violation'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('A violation was recorded today.'),
        findsNothing,
      );
      expect(find.textContaining('Pending'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await db.close();
    },
  );
  testWidgets('records explicit logical time and rejects future occurrence', (
    tester,
  ) async {
    final db = await LocalDatabase.open(NativeDatabase.memory());
    final repository = DailyConstantsRepository(db);
    await repository.insertConstant(
      fixture(measure: Measurement.time(TimeComparison.at, 0)),
      LocalOperation('create'),
    );
    final service = DailyConstantsService(repository, TestClock(now));
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(body: LocalToday(service: service)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('قراءة تجريبية'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '00:01');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(await db.select(db.dailyRecords).get(), isEmpty);
    expect(find.textContaining('Enter a valid time'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '٠٠:٠٠');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(
      (await db.select(db.dailyRecords).get()).single.occurredAt,
      midnight,
    );
    expect(find.textContaining('Completed provisionally'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await db.close();
  });
  testWidgets('time correction displays and preserves the existing instant', (
    tester,
  ) async {
    final db = await LocalDatabase.open(NativeDatabase.memory());
    final repository = DailyConstantsRepository(db);
    await repository.insertConstant(
      fixture(measure: Measurement.time(TimeComparison.at, 0)),
      LocalOperation('create'),
    );
    final service = DailyConstantsService(repository, TestClock(now));
    await service.setDailyValue(
      operationId: 'initial',
      id: id,
      date: date,
      value: midnight + 10000,
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(body: LocalToday(service: service)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('قراءة تجريبية'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      '00:00',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(
      (await db.select(db.dailyRecords).get()).single.occurredAt,
      midnight + 10000,
    );
    await tester.pumpWidget(const SizedBox());
    await db.close();
  });
  testWidgets('converts exact units and adjusts the saved quantity', (
    tester,
  ) async {
    final db = await LocalDatabase.open(NativeDatabase.memory());
    final repository = DailyConstantsRepository(db);
    await repository.insertConstant(
      fixture(
        measure: Measurement.quantity(NumericComparison.atLeast, 1, unit: 'mL'),
      ),
      LocalOperation('create'),
    );
    final service = DailyConstantsService(repository, TestClock(now));
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(body: LocalToday(service: service)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('قراءة تجريبية'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('L').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '٠٫٥');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect((await db.select(db.dailyRecords).get()).single.actualValue, 500);
    await tester.tap(find.text('قراءة تجريبية'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('+1 mL'));
    await tester.pumpAndSettle();
    expect((await db.select(db.dailyRecords).get()).single.actualValue, 501);
    await tester.tap(find.text('قراءة تجريبية'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('−1 mL'));
    await tester.pumpAndSettle();
    expect((await db.select(db.dailyRecords).get()).single.actualValue, 500);
    await tester.pumpWidget(const SizedBox());
    await db.close();
  });
}
