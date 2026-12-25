import 'dart:convert';
import 'dart:math' as math;

import 'package:app/core/database/local_database.dart';
import 'package:app/core/database/local_outbox.dart';
import 'package:app/core/localization/generated/app_localizations.dart';
import 'package:app/core/preferences/display_preferences.dart';
import 'package:app/features/auth/services/device_init_service.dart';
import 'package:app/features/auth/services/owner_auth_service.dart';
import 'package:app/features/backup/models/mod_backup.dart';
import 'package:app/features/backup/services/backup_codec.dart';
import 'package:app/features/backup/services/backup_file_picker.dart';
import 'package:app/features/backup/services/backup_service.dart';
import 'package:app/features/backup/services/restore_service.dart';
import 'package:app/features/daily_constants/repositories/daily_constants_repository.dart';
import 'package:app/features/settings/screens/s_cloud_backup_settings.dart';
import 'package:app/features/sync/models/mod_sync.dart';
import 'package:app/features/sync/repositories/sync_store.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/owner_auth_service_test.dart';
import '../backup/backup_and_restore_test.dart';
import '../daily_constants/repositories/fixtures.dart';
import '../sync/sync_engine_test.dart';

final class FakeBackupFilePicker implements BackupFilePicker {
  ExportPickResult exportResult = ExportPickResult(
    status: FilePickStatus.success,
    uri: Uri.parse('file:///tmp/test.thawabiti'),
  );
  ImportPickResult importResult = const ImportPickResult(
    status: FilePickStatus.cancelled,
  );
  String? lastSavedFileName;
  String? lastSavedContent;

  @override
  Future<ExportPickResult> saveEncryptedExport({
    required String fileName,
    required String envelopeJson,
  }) async {
    lastSavedFileName = fileName;
    lastSavedContent = envelopeJson;
    return exportResult;
  }

  @override
  Future<ImportPickResult> pickEncryptedImport() async => importResult;
}

Future<void> _pumpUntilFound(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 40 && finder.evaluate().isEmpty; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'settings handles disabled state, picker errors, wrong passphrase, confirmation, and conflict resolution',
    (tester) async {
      final db = await LocalDatabase.open(NativeDatabase.memory());
      final repo = DailyConstantsRepository(db);
      await DeviceInitService(db).bindAndInitialize(
        approvedOwnerUid: 'synthetic-owner',
        generation: 'gen-1',
        initialRevision: 1,
        clock: TestClock(now),
      );
      await repo.insertConstant(fixture(), LocalOperation('seed'));
      final store = SyncStore(db, repo);
      // Seed a conflict with dynamic Map decoded from JSON (regression for TypeError).
      await store.markConflict(
        SyncConflict(
          operationId: 'seed',
          entityType: 'daily_records',
          entityKey: jsonEncode([id, date]),
          cloudRevision: 2,
          resolution: const ConflictResolution(
            kind: ConflictKind.differentRecordTotals,
            action: ConflictAction.requireUserChoice,
            reason: 'Differing values',
          ),
          localPayload: const {
            'record': {'actual_value': 10},
          },
          cloudPayload: const {
            'record': {'actual_value': 15},
          },
        ),
      );
      final picker = FakeBackupFilePicker();
      final codec = BackupCodec(random: math.Random(1));
      final backupCloud = FakeBackupCloud();
      final backupService = BackupService(backupCloud);
      final restoreService = RestoreService(
        auth: OwnerAuthService(FakeGateway()),
        cloud: FakeCloudRepository(serverTime: now),
        backupCloud: backupCloud,
        backupService: backupService,
        codec: codec,
      );
      var changedCalls = 0;

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: CloudBackupSettings(
            db: db,
            store: store,
            clock: TestClock(now),
            appVersion: '1.30.133',
            filePicker: picker,
            codec: codec,
            approvedOwnerUid: 'synthetic-owner',
            restoreService: restoreService,
            onDataChanged: () => changedCalls++,
            kdfParams: const Argon2Params.test(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('المزامنة السحابية غير متاحة حاليًا.'), findsOneWidget);

      // Resolve conflict using decoded Map<String, dynamic> cloudPayload.
      await tester.tap(find.text('اعتماد السحابي'));
      await tester.pumpAndSettle();
      expect(changedCalls, 1);
      expect((await store.outboxOrdered()).single.status, 'Pending');

      // Export cancellation.
      picker.exportResult = const ExportPickResult(
        status: FilePickStatus.cancelled,
      );
      await tester.ensureVisible(find.text('تصدير ملف مشفر'));
      await tester.tap(find.text('تصدير ملف مشفر'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'pw-123');
      await tester.tap(find.text('حفظ'));
      await _pumpUntilFound(tester, find.text('أُلغي اختيار الملف.'));
      expect(picker.lastSavedFileName, endsWith('.thawabiti'));

      // Specific picker errors: tooLarge, emptyFile, invalidEncoding, platformError.
      for (final (err, expected) in const [
        (FilePickError.tooLarge, 'حجم الملف يتجاوز الحد المسموح به.'),
        (FilePickError.emptyFile, 'الملف المختار فارغ.'),
        (FilePickError.invalidEncoding, 'تعذر قراءة الملف كنص UTF-8 صالح.'),
        (FilePickError.platformError, 'تعذر قراءة أو حفظ الملف.'),
      ]) {
        picker.importResult = ImportPickResult(
          status: FilePickStatus.failed,
          error: err,
        );
        await tester.ensureVisible(find.text('استيراد ملف مشفر'));
        await tester.tap(find.text('استيراد ملف مشفر'));
        await tester.pumpAndSettle();
        expect(find.text(expected), findsOneWidget);
      }

      // Successful export -> wrong passphrase -> corrupt file -> valid import with confirm.
      picker.exportResult = ExportPickResult(
        status: FilePickStatus.success,
        uri: Uri.parse('file:///tmp/ok.thawabiti'),
      );
      await tester.ensureVisible(find.text('تصدير ملف مشفر'));
      await tester.tap(find.text('تصدير ملف مشفر'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'pw-123');
      await tester.tap(find.text('حفظ'));
      await _pumpUntilFound(tester, find.text('حُفظت النسخة المشفرة.'));

      // Wrong passphrase.
      picker.importResult = ImportPickResult(
        status: FilePickStatus.success,
        content: picker.lastSavedContent,
      );
      await tester.tap(find.text('استيراد ملف مشفر'));
      await tester.pumpAndSettle();
      expect(find.text('تأكيد استيراد النسخة المشفرة'), findsOneWidget);
      await tester.tap(find.text('استيراد ملف مشفر').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'wrong');
      await tester.tap(find.text('حفظ'));
      await _pumpUntilFound(
        tester,
        find.text('عبارة المرور غير صحيحة أو الملف تالف.'),
      );

      // Corrupt non-JSON envelope.
      picker.importResult = const ImportPickResult(
        status: FilePickStatus.success,
        content: '{corrupt',
      );
      await tester.tap(find.text('استيراد ملف مشفر'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('استيراد ملف مشفر').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'pw-123');
      await tester.tap(find.text('حفظ'));
      await _pumpUntilFound(
        tester,
        find.text('عبارة المرور غير صحيحة أو الملف تالف.'),
      );

      // Valid import succeeds and fires onDataChanged.
      picker.importResult = ImportPickResult(
        status: FilePickStatus.success,
        content: picker.lastSavedContent,
      );
      await tester.tap(find.text('استيراد ملف مشفر'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('استيراد ملف مشفر').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'pw-123');
      await tester.tap(find.text('حفظ'));
      await _pumpUntilFound(
        tester,
        find.text('استُعيدت النسخة المشفرة مع حفظ حدود الإغلاق.'),
      );
      expect(changedCalls, 2);
      await tester.pumpWidget(const SizedBox());
      await db.close();
    },
  );

  testWidgets(
    'settings displays preferences, honest storage estimate, unavailable state, and 80% backup suspension',
    (tester) async {
      final db = await LocalDatabase.open(NativeDatabase.memory());
      final repo = DailyConstantsRepository(db);
      await DeviceInitService(db).bindAndInitialize(
        approvedOwnerUid: 'synthetic-owner',
        generation: 'gen-1',
        initialRevision: 1,
        clock: TestClock(now),
      );
      final store = SyncStore(db, repo);
      final backupCloud = FakeBackupCloud()..failList = true;
      final backupService = BackupService(backupCloud);
      String? pickedLang;
      ThemeMode? pickedTheme;
      GlassLevel? pickedGlass;

      Widget buildSettings() => MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: CloudBackupSettings(
          db: db,
          store: store,
          clock: TestClock(now),
          appVersion: '1.30.135',
          filePicker: FakeBackupFilePicker(),
          codec: BackupCodec(random: math.Random(2)),
          backupService: backupService,
          displayPreferences: const DisplayPreferences(),
          onLanguageChanged: (v) => pickedLang = v,
          onThemeChanged: (v) => pickedTheme = v,
          onGlassChanged: (v) => pickedGlass = v,
          kdfParams: const Argon2Params.test(),
        ),
      );

      // Unavailable cloud metadata must never display 0.0%.
      await tester.pumpWidget(buildSettings());
      await tester.pumpAndSettle();
      expect(find.text('الإعدادات'), findsOneWidget);
      expect(
        find.text('التقدير غير متاح حاليًا (تعذرت قراءة بيانات السحابة).'),
        findsOneWidget,
      );
      expect(find.text('~0.0%'), findsNothing);

      // Change display preferences via dropdowns.
      await tester.tap(find.text('العربية'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('English').last);
      await tester.pumpAndSettle();
      expect(pickedLang, 'en');

      await tester.tap(find.text('حسب النظام'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('داكن').last);
      await tester.pumpAndSettle();
      expect(pickedTheme, ThemeMode.dark);

      await tester.tap(find.text('زجاج كامل'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('صلب').last);
      await tester.pumpAndSettle();
      expect(pickedGlass, GlassLevel.solid);

      // >=80% estimate disables manual cloud backup but leaves local export active.
      backupCloud.failList = false;
      backupCloud.manifests['m1'] = BackupManifest(
        backupId: 'm1',
        backupType: BackupType.manual,
        specificationVersion: '4.0.0',
        appVersion: '1.30.135',
        sourceGeneration: 'gen-1',
        sourceRevision: 1,
        createdAt: now,
        completedAt: now,
        chunkCount: 0,
        totalBytes: (sparkStorageQuotaBytes * 0.82).round(),
        checksum: 'abc',
        status: BackupStatus.complete,
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(buildSettings());
      await tester.pumpAndSettle();
      expect(find.textContaining('82.0%'), findsOneWidget);
      expect(
        find.text(
          'بلغ التقدير 80%؛ عُلّقت النسخ السحابية غير الضرورية. يمكنك التصدير محليًا.',
        ),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('نسخة سحابية يدوية'));
      final manualBtn = tester.widget<ButtonStyleButton>(
        find.ancestor(
          of: find.text('نسخة سحابية يدوية'),
          matching: find.bySubtype<ButtonStyleButton>(),
        ),
      );
      await tester.scrollUntilVisible(
        find.text('تصدير ملف مشفر'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      final exportBtn = tester.widget<ButtonStyleButton>(
        find.ancestor(
          of: find.text('تصدير ملف مشفر'),
          matching: find.bySubtype<ButtonStyleButton>(),
        ),
      );
      expect(manualBtn.onPressed, isNull);
      expect(exportBtn.onPressed, isNotNull);

      await tester.pumpWidget(const SizedBox());
      await db.close();
    },
  );
}
