import 'dart:io';

import 'package:app/core/database/local_database.dart';
import 'package:app/core/localization/generated/app_localizations.dart';
import 'package:app/core/time/mod_recurrence.dart';
import 'package:app/features/daily_constants/repositories/daily_constants_repository.dart';
import 'package:app/features/daily_constants/models/mod_measurement.dart';
import 'package:app/features/daily_constants/models/mod_lifecycle_transition.dart';
import 'package:app/features/daily_constants/screens/s_constants_management.dart';
import 'package:app/features/daily_constants/services/daily_constants_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../repositories/fixtures.dart';

void main() {
  testWidgets('validates and persists count target and comparison', (
    tester,
  ) async {
    final db = await LocalDatabase.open(NativeDatabase.memory());
    final repository = DailyConstantsRepository(db);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: ConstantsManagement(
          service: DailyConstantsService(repository, TestClock(now)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add constant'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Reading');
    await tester.tap(find.text('Yes / no'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Count').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(
      find.text('Enter a valid name, schedule, target and unit.'),
      findsOneWidget,
    );
    expect(await repository.constants(), isEmpty);
    await tester.enterText(find.byType(TextField).at(1), '12');
    await tester.enterText(find.byType(TextField).at(2), 'pages');
    await tester.tap(find.text('At least'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('At most').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    final measurement = (await repository.constants())
        .single
        .criteriaVersions
        .single
        .measurement;
    expect(measurement.type, MeasurementType.count);
    expect(measurement.comparison, NumericComparison.atMost);
    expect(measurement.targetValue, 12);
    expect(measurement.unit, 'pages');
    await tester.pumpWidget(const SizedBox());
    await db.close();
  });
  testWidgets('creates duration and quantity with exact integer targets', (
    tester,
  ) async {
    final db = await LocalDatabase.open(NativeDatabase.memory());
    final repository = DailyConstantsRepository(db);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: ConstantsManagement(
          service: DailyConstantsService(repository, TestClock(now)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final kind in ['Duration', 'Quantity']) {
      await tester.tap(find.text('Add constant'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, kind);
      await tester.tap(find.text('Yes / no'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(kind).last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(1), '1500');
      if (kind == 'Quantity') {
        await tester.enterText(find.byType(TextField).at(2), 'mL');
      }
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
    }
    final values = await repository.constants();
    final duration = values
        .singleWhere((c) => c.name == 'Duration')
        .criteriaVersions
        .single
        .measurement;
    final quantity = values
        .singleWhere((c) => c.name == 'Quantity')
        .criteriaVersions
        .single
        .measurement;
    expect(duration.type, MeasurementType.duration);
    expect(duration.targetValue, 1500);
    expect(quantity.type, MeasurementType.quantity);
    expect(quantity.targetValue, 1500);
    expect(quantity.unit, 'mL');
    await tester.pumpWidget(const SizedBox());
    await db.close();
  });
  testWidgets('accepts Arabic digits and rejects overflow before saving', (
    tester,
  ) async {
    final db = await LocalDatabase.open(NativeDatabase.memory());
    final repository = DailyConstantsRepository(db);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: ConstantsManagement(
          service: DailyConstantsService(repository, TestClock(now)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('إضافة ثابت'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'ماء');
    await tester.tap(find.text('نعم / لا'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('كمية').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(1), '٩٠٠٧١٩٩٢٥٤٧٤٠٩٩٢');
    await tester.enterText(find.byType(TextField).at(2), 'mL');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    expect(await repository.constants(), isEmpty);
    expect(
      find.text('أدخل اسمًا وتكرارًا وهدفًا ووحدة صالحة.'),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField).at(1), '١٢٣');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    expect(
      (await repository.constants())
          .single
          .criteriaVersions
          .single
          .measurement
          .targetValue,
      123,
    );
    await tester.pumpWidget(const SizedBox());
    await db.close();
  });
  testWidgets(
    'time creation rejects impossible boundary and saves valid time',
    (tester) async {
      final db = await LocalDatabase.open(NativeDatabase.memory());
      final repository = DailyConstantsRepository(db);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: ConstantsManagement(
            service: DailyConstantsService(repository, TestClock(now)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add constant'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Wake');
      await tester.tap(find.text('Yes / no'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Time').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('At'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Before').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(1), '00:00');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(await repository.constants(), isEmpty);
      await tester.enterText(find.byType(TextField).at(1), '٠٦:٣٠');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      final time = (await repository.constants())
          .single
          .criteriaVersions
          .single
          .measurement
          .timeTarget!;
      expect(time.comparison, TimeComparison.before);
      expect(time.minute, 390);
      await tester.pumpWidget(const SizedBox());
      await db.close();
    },
  );
  testWidgets('today start requires explicit confirmation before persistence', (
    tester,
  ) async {
    final db = await LocalDatabase.open(NativeDatabase.memory());
    final repository = DailyConstantsRepository(db);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: ConstantsManagement(
          service: DailyConstantsService(repository, TestClock(now)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add constant'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Today task');
    await tester.tap(find.text('Tomorrow'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Today').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(await repository.constants(), isEmpty);
    expect(
      find.text(
        'The full target applies from the moment of saving. Only activity after activation counts.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Confirm start'));
    await tester.pumpAndSettle();
    expect((await repository.constants()).single.activationAt, now);
    await tester.pumpWidget(const SizedBox());
    await db.close();
  });
  testWidgets('edits details and appearance without replacing criteria', (
    tester,
  ) async {
    final db = await LocalDatabase.open(NativeDatabase.memory());
    final repository = DailyConstantsRepository(db);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: ConstantsManagement(
          service: DailyConstantsService(repository, TestClock(now)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add constant'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Original');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Original'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Renamed');
    await tester.enterText(find.byType(TextField).at(1), 'Details');
    await tester.ensureVisible(
      find.byType(DropdownButtonFormField<String>).first,
    );
    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Blue').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byType(DropdownButtonFormField<String>).last,
    );
    await tester.tap(find.byType(DropdownButtonFormField<String>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Book').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    final saved = (await repository.constants()).single;
    expect(saved.name, 'Renamed');
    expect(saved.description, 'Details');
    expect(saved.colorKey, 'blue');
    expect(saved.iconKey, 'book');
    expect(saved.criteriaVersions, hasLength(1));
    await tester.pumpWidget(const SizedBox());
    await db.close();
  });
  testWidgets('creates a constant with selected color and icon in Arabic RTL', (
    tester,
  ) async {
    final db = await LocalDatabase.open(NativeDatabase.memory());
    final repository = DailyConstantsRepository(db);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: ConstantsManagement(
          service: DailyConstantsService(repository, TestClock(now)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('إضافة ثابت'));
    await tester.pumpAndSettle();
    expect(
      Directionality.of(tester.element(find.text('إضافة ثابت').first)),
      TextDirection.rtl,
    );
    await tester.enterText(find.byType(TextField).first, 'رياضة');
    final colorField = find.widgetWithText(
      DropdownButtonFormField<String>,
      'اللون',
    );
    await tester.ensureVisible(colorField);
    await tester.tap(colorField);
    await tester.pumpAndSettle();
    await tester.tap(find.text('زمردي').last);
    await tester.pumpAndSettle();
    final iconField = find.widgetWithText(
      DropdownButtonFormField<String>,
      'الأيقونة',
    );
    await tester.ensureVisible(iconField);
    await tester.tap(iconField);
    await tester.pumpAndSettle();
    await tester.tap(find.text('رياضة').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    final saved = (await repository.constants()).single;
    expect(saved.name, 'رياضة');
    expect(saved.colorKey, 'emerald');
    expect(saved.iconKey, 'fitness');
    final icon = tester.widget<Icon>(find.byIcon(Icons.fitness_center));
    expect(icon.color, const Color(0xff008b68));
    await tester.pumpWidget(const SizedBox());
    await db.close();
  });
  testWidgets('previews and confirms criteria change before activation', (
    tester,
  ) async {
    final db = await LocalDatabase.open(NativeDatabase.memory());
    final repository = DailyConstantsRepository(db);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: ConstantsManagement(
          service: DailyConstantsService(repository, TestClock(now)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add constant'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Read');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit criteria'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yes / no'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Count').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '8');
    await tester.enterText(find.byType(TextField).at(1), 'pages');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Review criteria change'), findsOneWidget);
    expect(
      (await repository.constants())
          .single
          .criteriaVersions
          .single
          .measurement
          .type,
      MeasurementType.boolean,
    );
    await tester.tap(find.text('Confirm change'));
    await tester.pumpAndSettle();
    final saved = (await repository.constants()).single;
    expect(saved.criteriaVersions, hasLength(1));
    expect(saved.criteriaVersions.single.measurement.targetValue, 8);
    await tester.pumpWidget(const SizedBox());
    await db.close();
  });
  testWidgets('schedules and edits one future criteria version', (
    tester,
  ) async {
    final db = await LocalDatabase.open(NativeDatabase.memory());
    final repository = DailyConstantsRepository(db);
    final clock = TestClock(now);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: ConstantsManagement(
          service: DailyConstantsService(repository, clock),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add constant'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Read');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    clock.instant += const Duration(days: 1).inMilliseconds;
    await tester.tap(find.byTooltip('Edit criteria'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yes / no'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Count').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '8');
    await tester.enterText(find.byType(TextField).at(1), 'pages');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm change'));
    await tester.pumpAndSettle();
    var saved = (await repository.constants()).single;
    expect(saved.criteriaVersions, hasLength(2));
    expect(
      saved.criteriaVersions.first.measurement.type,
      MeasurementType.boolean,
    );
    expect(saved.criteriaVersions.last.measurement.targetValue, 8);
    await tester.tap(find.byTooltip('Edit criteria'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit criteria').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '9');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm change'));
    await tester.pumpAndSettle();
    saved = (await repository.constants()).single;
    expect(saved.criteriaVersions, hasLength(2));
    expect(saved.criteriaVersions.last.measurement.targetValue, 9);
    await tester.tap(find.byTooltip('Edit criteria'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel future change'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm change'));
    await tester.pumpAndSettle();
    saved = (await repository.constants()).single;
    expect(saved.criteriaVersions, hasLength(1));
    expect(
      saved.criteriaVersions.first.measurement.type,
      MeasurementType.boolean,
    );
    await tester.pumpWidget(const SizedBox());
    await db.close();
  });
  testWidgets('archives and reactivates a constant through lifecycle history', (
    tester,
  ) async {
    final db = await LocalDatabase.open(NativeDatabase.memory());
    final repository = DailyConstantsRepository(db);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: ConstantsManagement(
          service: DailyConstantsService(repository, TestClock(now)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add constant'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Read');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PopupMenuButton<LifecycleState>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pause').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm change'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PopupMenuButton<LifecycleState>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Resume').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm change'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PopupMenuButton<LifecycleState>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Archive').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm change'));
    await tester.pumpAndSettle();
    expect(find.text('Read'), findsNothing);
    await tester.tap(find.text('Archived'));
    await tester.pumpAndSettle();
    expect(find.text('Read'), findsOneWidget);
    await tester.tap(find.byType(PopupMenuButton<LifecycleState>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reactivate').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm change'));
    await tester.pumpAndSettle();
    final constant = (await repository.constants()).single;
    final events = await repository.transitions(constant.id);
    expect(events.map((e) => e.targetState), [
      LifecycleState.paused,
      LifecycleState.active,
      LifecycleState.archived,
      LifecycleState.active,
    ]);
    expect(constant.criteriaVersions, hasLength(1));
    await tester.pumpWidget(const SizedBox());
    await db.close();
  });
  testWidgets('creates an abstinence constant', (tester) async {
    final db = await LocalDatabase.open(NativeDatabase.memory());
    final repository = DailyConstantsRepository(db);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: ConstantsManagement(
          service: DailyConstantsService(repository, TestClock(now)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add constant'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Abstain');
    await tester.tap(find.text('Yes / no'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abstinence').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(
      (await repository.constants())
          .single
          .criteriaVersions
          .single
          .measurement
          .type,
      MeasurementType.abstinence,
    );
    await tester.pumpWidget(const SizedBox());
    await db.close();
  });
  testWidgets('persists selected weekdays and weekly quota', (tester) async {
    final db = await LocalDatabase.open(NativeDatabase.memory());
    final repository = DailyConstantsRepository(db);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: ConstantsManagement(
          service: DailyConstantsService(repository, TestClock(now)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add constant'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Selected');
    await tester.tap(find.text('Every day'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Selected days').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saturday'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    final first = (await repository.constants()).single;
    expect(
      first.criteriaVersions.single.recurrence.weekdaysMask,
      Recurrence.weekdayBit(DateTime.saturday),
    );
    await tester.tap(find.text('Add constant'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Quota');
    await tester.tap(find.text('Every day'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Weekly quota').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('1').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('3').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    final values = await repository.constants();
    expect(
      values
          .singleWhere((c) => c.name == 'Quota')
          .criteriaVersions
          .single
          .recurrence
          .weeklyQuota,
      3,
    );
    await tester.pumpWidget(const SizedBox());
    await db.close();
  });
  testWidgets('creates a constant in SQLite with a durable outbox entry', (
    tester,
  ) async {
    final directory = Directory.systemTemp.createTempSync('constants_ui_');
    final file = File('${directory.path}/data.sqlite');
    var db = (await tester.runAsync(
      () => LocalDatabase.open(NativeDatabase(file)),
    ))!;
    final service = DailyConstantsService(
      DailyConstantsRepository(db),
      TestClock(now),
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: ConstantsManagement(service: service),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('إضافة ثابت'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'قراءة');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    expect(find.text('قراءة'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() async {
      await db.close();
      db = await LocalDatabase.open(NativeDatabase(file));
      final constants = await DailyConstantsRepository(db).constants();
      expect(constants.single.name, 'قراءة');
      final operations = await db.select(db.syncOutbox).get();
      expect(
        operations.where(
          (op) =>
              op.entityType == 'daily_constants' &&
              op.operationType == 'create',
        ),
        hasLength(1),
      );
      await db.close();
      await directory.delete(recursive: true);
    });
  });

  testWidgets(
    'create, edit details, criteria change/cancel, and lifecycle show no false error snackbar',
    (tester) async {
      final db = await LocalDatabase.open(NativeDatabase.memory());
      final repository = DailyConstantsRepository(db);
      final service = DailyConstantsService(repository, TestClock(now));
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: ConstantsManagement(service: service),
        ),
      );
      await tester.pumpAndSettle();

      // Create
      await tester.tap(find.text('Add constant'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Alpha');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
      expect(find.text('Alpha'), findsOneWidget);

      // Edit details
      await tester.tap(find.text('Alpha'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(1), 'Note');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);

      // Edit initial criteria
      await tester.tap(find.byTooltip('Edit criteria'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yes / no'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Abstinence').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm change'));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);

      // Pause -> Resume -> Archive -> Reactivate
      for (final action in ['Pause', 'Resume', 'Archive']) {
        await tester.tap(find.byIcon(Icons.more_vert));
        await tester.pumpAndSettle();
        await tester.tap(find.text(action));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Confirm change'));
        await tester.pumpAndSettle();
        expect(find.byType(SnackBar), findsNothing, reason: action);
      }
      await tester.tap(find.text('Archived'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reactivate'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm change'));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing, reason: 'Reactivate');

      await tester.pumpWidget(const SizedBox());
      await db.close();
    },
  );
}
