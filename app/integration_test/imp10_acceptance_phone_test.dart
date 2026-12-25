import 'dart:convert';
import 'dart:io';

import 'package:app/core/database/local_database.dart';
import 'package:app/core/localization/generated/app_localizations.dart';
import 'package:app/core/preferences/display_preferences.dart';
import 'package:app/core/theme/glass_theme.dart';
import 'package:app/core/time/logical_calendar.dart';
import 'package:app/core/time/mod_recurrence.dart';
import 'package:app/features/auth/services/device_init_service.dart';
import 'package:app/features/backup/models/mod_backup.dart';
import 'package:app/features/backup/services/backup_codec.dart';
import 'package:app/features/backup/services/backup_service.dart';
import 'package:app/features/backup/services/restore_service.dart';
import 'package:app/features/daily_constants/models/mod_constant_change.dart';
import 'package:app/features/daily_constants/models/mod_daily_record.dart';
import 'package:app/features/daily_constants/models/mod_lifecycle_transition.dart';
import 'package:app/features/daily_constants/models/mod_measurement.dart';
import 'package:app/features/daily_constants/models/recording_request.dart';
import 'package:app/features/daily_constants/repositories/daily_constants_repository.dart';
import 'package:app/features/daily_constants/screens/s_local_workspace.dart';
import 'package:app/features/daily_constants/services/daily_constants_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../test/features/daily_constants/repositories/fixtures.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'IMP-10 isolated Android acceptance: 6 measurements, 3 recurrences, history, clock, backup, 12-combo UI & perf',
    (tester) async {
      final root = await getApplicationSupportDirectory();
      final sandbox = await root.createTemp('imp10-accept-');
      addTearDown(() => sandbox.delete(recursive: true));
      final dbFile = File('${sandbox.path}/imp10.sqlite');
      Future<LocalDatabase> open() =>
          LocalDatabase.open(NativeDatabase.createInBackground(dbFile));

      var db = await open();
      final day1 = '2026-12-19'; // Saturday (week start in UTC+01:00)
      final day2 = '2026-12-20';
      final day3 = '2026-12-21';
      final t1 = LogicalCalendar.dayStart(day1) + 60 * 60 * 1000; // 01:00
      final t2 = LogicalCalendar.dayStart(day2) + 60 * 60 * 1000;
      final t3 = LogicalCalendar.dayStart(day3) + 60 * 60 * 1000;
      final clock = TestClock(t1);

      await DeviceInitService(db).bindAndInitialize(
        approvedOwnerUid: 'synthetic-imp10-owner',
        generation: 'gen-imp10',
        initialRevision: 0,
        clock: clock,
      );
      var repo = DailyConstantsRepository(db);

      Future<String> createToday(
        String opId,
        String name,
        Measurement m,
        Recurrence r,
      ) async {
        final req = CreateConstant(
          opId,
          name,
          Criteria(m, r),
          start: const Start.today(),
        );
        final prev = await repo.preview(req, clock);
        final receipt = await repo.applyChange(req, clock, confirmed: prev);
        return receipt.id;
      }

      final dbSw = Stopwatch()..start();
      // 1. All 6 measurement types + all 3 recurrence types (Daily, SpecificDays, WeeklyQuota)
      final boolId = await createToday(
        'c-bool',
        'صلاة الضحى تجريبي',
        const Measurement.boolean(),
        const Recurrence.daily(),
      );
      final countId = await createToday(
        'c-count',
        'قراءة عددية طويلة للتحقق من القص والاتجاه',
        Measurement.count(NumericComparison.atLeast, 10, unit: 'صفحة'),
        const Recurrence.daily(),
      );
      final durId = await createToday(
        'c-dur',
        'مدة تجريبية',
        Measurement.duration(NumericComparison.atLeast, 120000),
        Recurrence.specificDays(
          Recurrence.weekdayBit(DateTime.saturday) |
              Recurrence.weekdayBit(DateTime.sunday),
        ),
      );
      final qtyId = await createToday(
        'c-qty',
        'ماء تجريبي',
        Measurement.quantity(NumericComparison.atMost, 2000, unit: 'mL'),
        Recurrence.weeklyQuota(3),
      );
      final timeId = await createToday(
        'c-time',
        'موعد تجريبي',
        Measurement.time(TimeComparison.before, 6 * 60), // 06:00
        const Recurrence.daily(),
      );
      final absId = await createToday(
        'c-abs',
        'امتناع تجريبي',
        const Measurement.abstinence(),
        const Recurrence.daily(),
      );

      // Record all 6 types on day1 (with activation confirmation + conversions)
      await repo.applyRecording(
        RecordingRequest(
          operationId: 'r-bool-1',
          constantId: boolId,
          date: day1,
          action: RecordingAction.setValue,
          value: true,
          confirmAfterActivation: true,
        ),
        clock,
      );
      await repo.applyRecording(
        RecordingRequest(
          operationId: 'r-count-1',
          constantId: countId,
          date: day1,
          action: RecordingAction.setValue,
          value: 5,
          unit: 'صفحة',
          confirmAfterActivation: true,
        ),
        clock,
      );
      await repo.applyRecording(
        RecordingRequest(
          operationId: 'r-count-2',
          constantId: countId,
          date: day1,
          action: RecordingAction.adjustValue,
          value: 5,
          unit: 'صفحة',
          confirmAfterActivation: true,
        ),
        clock,
      );
      // Duration exact conversion: 2 min = 120000 ms
      await repo.applyRecording(
        RecordingRequest(
          operationId: 'r-dur-1',
          constantId: durId,
          date: day1,
          action: RecordingAction.setValue,
          value: '2',
          unit: 'min',
          confirmAfterActivation: true,
        ),
        clock,
      );
      // Quantity exact conversion: 1.5 L = 1500 mL (<= 2000 mL -> completed)
      await repo.applyRecording(
        RecordingRequest(
          operationId: 'r-qty-1',
          constantId: qtyId,
          date: day1,
          action: RecordingAction.setValue,
          value: '1.5',
          unit: 'L',
          confirmAfterActivation: true,
        ),
        clock,
      );
      // Time: 05:30 is after 01:00 activation? Record at 01:00 (matching < 06:00)
      await repo.applyRecording(
        RecordingRequest(
          operationId: 'r-time-1',
          constantId: timeId,
          date: day1,
          action: RecordingAction.setValue,
          value: t1,
          confirmAfterActivation: true,
        ),
        clock,
      );
      // Abstinence violation=false on open day stays Pending (no success before close)
      await repo.applyRecording(
        RecordingRequest(
          operationId: 'r-abs-1',
          constantId: absId,
          date: day1,
          action: RecordingAction.setViolation,
          value: false,
        ),
        clock,
      );
      expect(
        (await repo.evaluateDay(absId, day1, clock)).status,
        ObligationStatus.pending,
      );
      // Schedule criteria transition 10 -> 20 on countId effective day2
      final schedReq = ScheduleCriteria(
        'sc-count-20',
        countId,
        Criteria(
          Measurement.count(NumericComparison.atLeast, 20, unit: 'صفحة'),
          const Recurrence.daily(),
        ),
      );
      await repo.applyChange(
        schedReq,
        clock,
        confirmed: await repo.preview(schedReq, clock),
      );

      // Advance to day2 -> day1 is closed; confirm abstinence, verify excuse priority
      clock.instant = t2;
      await repo.applyRecording(
        RecordingRequest(
          operationId: 'r-abs-confirm',
          constantId: absId,
          date: day1,
          action: RecordingAction.confirmAbstinence,
        ),
        clock,
      );
      expect(
        (await repo.evaluateDay(absId, day1, clock)).status,
        ObligationStatus.completed,
      );
      // Excuse on completed day keeps Completed priority
      await repo.applyRecording(
        RecordingRequest(
          operationId: 'r-bool-exc',
          constantId: boolId,
          date: day1,
          action: RecordingAction.saveExcuse,
          reason: 'synthetic excuse',
        ),
        clock,
      );
      expect(
        (await repo.evaluateDay(boolId, day1, clock)).status,
        ObligationStatus.completed,
      );
      // Day1 count used original criteria (10), NOT day2 criteria (20)
      expect(
        (await repo.evaluateDay(countId, day1, clock)).status,
        ObligationStatus.completed,
      );
      // Historical correction: drop day1 count from 10 -> 5 -> missed, then excuse -> excused
      await repo.applyRecording(
        RecordingRequest(
          operationId: 'r-count-corr-miss',
          constantId: countId,
          date: day1,
          action: RecordingAction.setValue,
          value: 5,
          unit: 'صفحة',
          confirmAfterActivation: true,
        ),
        clock,
      );
      expect(
        (await repo.evaluateDay(countId, day1, clock)).status,
        ObligationStatus.missed,
      );
      await repo.applyRecording(
        RecordingRequest(
          operationId: 'r-count-exc',
          constantId: countId,
          date: day1,
          action: RecordingAction.saveExcuse,
          reason: 'historical excuse',
        ),
        clock,
      );
      expect(
        (await repo.evaluateDay(countId, day1, clock)).status,
        ObligationStatus.excused,
      );

      // Pause mid-day2 preserves day2's obligation (AC09); archive on day3 closes day2 as missed (AC11)
      await repo.changeLifecycle(
        operationId: 'lc-pause-bool',
        id: boolId,
        target: LifecycleState.paused,
        clock: clock,
      );
      clock.instant = t3;
      await repo.changeLifecycle(
        operationId: 'lc-arch-bool',
        id: boolId,
        target: LifecycleState.archived,
        clock: clock,
      );
      var statsBool = await repo.statistics(boolId, clock);
      expect(statsBool.longestDaily, 1);
      expect(statsBool.missed, 1);
      expect(statsBool.currentStreak, 0);
      // Excusing day2 while archived preserves the streak from day1 (AC05/AC07/AC11)
      await repo.applyRecording(
        RecordingRequest(
          operationId: 'r-bool-exc-d2',
          constantId: boolId,
          date: day2,
          action: RecordingAction.saveExcuse,
          reason: 'synthetic day2 excuse',
        ),
        clock,
      );
      statsBool = await repo.statistics(boolId, clock);
      expect(statsBool.missed, 0);
      expect(statsBool.currentStreak, 1);

      // Clock contradiction check (IMP07-D01): rollback behind closed day1
      clock.instant = t1;
      final badTime = await repo.refreshSchedule(clock);
      expect(badTime.time.hasContradiction, isTrue);
      clock.instant = t3;
      final restoredTime = await repo.refreshSchedule(clock);
      expect(restoredTime.time.hasContradiction, isFalse);

      // Close and reopen SQLite -> all 6 constants and facts persist intact
      await db.close();
      db = await open();
      repo = DailyConstantsRepository(db);
      expect(await repo.constants(), hasLength(6));
      expect(
        (await repo.evaluateDay(countId, day1, clock)).status,
        ObligationStatus.excused,
      );
      expect(
        (await repo.evaluateDay(durId, day1, clock)).status,
        ObligationStatus.completed,
      );
      expect(
        (await repo.evaluateDay(qtyId, day1, clock)).status,
        ObligationStatus.completed,
      );
      expect(
        (await repo.evaluateDay(timeId, day1, clock)).status,
        ObligationStatus.completed,
      );
      dbSw.stop();

      // 2. Encrypted external backup round-trip + wrong passphrase + tamper rejection on device CPU
      final snapshot = await BackupService.captureLocalSnapshot(
        db,
        sourceGeneration: 'gen-imp10',
        sourceRevision: 0,
        createdAt: t3,
        requireCleanOutbox: false,
      );
      final codec = BackupCodec();
      final encSw = Stopwatch()..start();
      final env = await codec.encryptExternalExport(
        snapshot: snapshot,
        passphrase: 'imp10-synthetic-passphrase',
        kdfParams: const Argon2Params.production(),
      );
      encSw.stop();
      await expectLater(
        codec.decryptExternalExport(envelopeJson: env, passphrase: 'wrong-pw'),
        throwsA(anything),
      );
      final decodedEnv = jsonDecode(env) as Map<String, dynamic>;
      final cipher = decodedEnv['ciphertext_b64'] as String;
      decodedEnv['ciphertext_b64'] =
          (cipher.startsWith('A') ? 'B' : 'A') + cipher.substring(1);
      final tampered = jsonEncode(decodedEnv);
      await expectLater(
        codec.decryptExternalExport(
          envelopeJson: tampered,
          passphrase: 'imp10-synthetic-passphrase',
        ),
        throwsA(anything),
      );
      final dec = await codec.decryptExternalExport(
        envelopeJson: env,
        passphrase: 'imp10-synthetic-passphrase',
      );
      await RestoreService.validateSnapshotInMemory(dec);

      // 3. Full 12-combination UI Matrix (ar/en × Light/Dark × Full/Reduced/Solid) + System at 320×640, 2× text scale
      final service = DailyConstantsService(repo, clock);
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final uiSw = Stopwatch()..start();
      var combos = 0;
      for (final lang in ['ar', 'en']) {
        for (final mode in [ThemeMode.light, ThemeMode.dark]) {
          for (final glass in GlassLevel.values) {
            await tester.pumpWidget(
              MediaQuery(
                data: const MediaQueryData(
                  size: Size(320, 640),
                  textScaler: TextScaler.linear(2.0),
                ),
                child: MaterialApp(
                  locale: Locale(lang),
                  themeMode: mode,
                  theme: buildThawabitiTheme(
                    brightness: Brightness.light,
                    glass: glass,
                    language: lang,
                  ),
                  darkTheme: buildThawabitiTheme(
                    brightness: Brightness.dark,
                    glass: glass,
                    language: lang,
                  ),
                  supportedLocales: AppLocalizations.supportedLocales,
                  localizationsDelegates:
                      AppLocalizations.localizationsDelegates,
                  home: LocalWorkspace(service: service),
                ),
              ),
            );
            await tester.pumpAndSettle();
            if (glass == GlassLevel.solid) {
              expect(find.byType(BackdropFilter), findsNothing);
            }
            expect(tester.takeException(), isNull, reason: '$lang/$mode/$glass');
            combos++;
          }
        }
      }
      // Also verify System theme mode + tab switching across all 4 tabs
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          themeMode: ThemeMode.system,
          theme: buildThawabitiTheme(
            brightness: Brightness.light,
            glass: GlassLevel.full,
            language: 'ar',
          ),
          darkTheme: buildThawabitiTheme(
            brightness: Brightness.dark,
            glass: GlassLevel.full,
            language: 'ar',
          ),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: LocalWorkspace(service: service),
        ),
      );
      await tester.pumpAndSettle();
      for (final tab in ['الثوابت', 'السجل', 'الإحصائيات', 'اليوم']) {
        await tester.tap(find.text(tab).last);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'tab $tab');
      }
      uiSw.stop();

      debugPrint(
        'IMP10_PHONE_METRICS combos=$combos db_ms=${dbSw.elapsedMilliseconds} '
        'argon2_enc_ms=${encSw.elapsedMilliseconds} ui_matrix_ms=${uiSw.elapsedMilliseconds}',
      );
      await tester.pumpWidget(const SizedBox());
      await db.close();
    },
  );
}
