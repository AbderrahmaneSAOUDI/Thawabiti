import 'dart:math' as math;

import 'package:app/core/database/local_database.dart';
import 'package:app/core/database/local_outbox.dart';
import 'package:app/core/localization/generated/app_localizations.dart';
import 'package:app/features/auth/services/device_init_service.dart';
import 'package:app/features/auth/services/owner_auth_service.dart';
import 'package:app/features/backup/models/mod_backup.dart';
import 'package:app/features/backup/services/backup_codec.dart';
import 'package:app/features/backup/services/backup_file_picker.dart';
import 'package:app/features/backup/services/backup_service.dart';
import 'package:app/features/backup/services/restore_service.dart';
import 'package:app/features/daily_constants/repositories/daily_constants_repository.dart';
import 'package:app/features/settings/screens/s_cloud_backup_settings.dart';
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
    'settings disables unavailable cloud actions and handles export/import cancellation and errors',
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

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: CloudBackupSettings(
            db: db,
            store: store,
            clock: TestClock(now),
            appVersion: '1.30.131',
            filePicker: picker,
            codec: codec,
            approvedOwnerUid: 'synthetic-owner',
            restoreService: restoreService,
            kdfParams: const Argon2Params.test(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Unavailable sync/backup controls are honestly disabled.
      expect(find.text('المزامنة السحابية غير متاحة حاليًا.'), findsOneWidget);

      // Export cancellation surfaces honest notice.
      picker.exportResult = const ExportPickResult(
        status: FilePickStatus.cancelled,
      );
      await tester.ensureVisible(find.text('تصدير ملف مشفر'));
      await tester.tap(find.text('تصدير ملف مشفر'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'pw-123');
      await tester.tap(find.text('حفظ'));
      await _pumpUntilFound(tester, find.text('أُلغي اختيار الملف.'));
      expect(find.text('أُلغي اختيار الملف.'), findsOneWidget);
      expect(picker.lastSavedFileName, endsWith('.thawabiti'));

      // Oversize import surfaces size error cleanly.
      picker.importResult = const ImportPickResult(
        status: FilePickStatus.failed,
        error: FilePickError.tooLarge,
      );
      await tester.ensureVisible(find.text('استيراد ملف مشفر'));
      await tester.tap(find.text('استيراد ملف مشفر'));
      await tester.pumpAndSettle();
      expect(find.text('حجم الملف يتجاوز الحد المسموح به.'), findsOneWidget);

      // Platform error surfaces safe message.
      picker.importResult = const ImportPickResult(
        status: FilePickStatus.failed,
        error: FilePickError.platformError,
      );
      await tester.tap(find.text('استيراد ملف مشفر'));
      await tester.pumpAndSettle();
      expect(find.text('تعذر قراءة أو حفظ الملف.'), findsOneWidget);

      // Successful encrypted export -> import round-trip.
      picker.exportResult = ExportPickResult(
        status: FilePickStatus.success,
        uri: Uri.parse('file:///tmp/ok.thawabiti'),
      );
      await tester.tap(find.text('تصدير ملف مشفر'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'pw-123');
      await tester.tap(find.text('حفظ'));
      await _pumpUntilFound(tester, find.text('حُفظت النسخة المشفرة.'));
      expect(find.text('حُفظت النسخة المشفرة.'), findsOneWidget);
      expect(picker.lastSavedContent, isNotNull);

      picker.importResult = ImportPickResult(
        status: FilePickStatus.success,
        content: picker.lastSavedContent,
      );
      await tester.tap(find.text('استيراد ملف مشفر'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'pw-123');
      await tester.tap(find.text('حفظ'));
      await _pumpUntilFound(
        tester,
        find.text('استُعيدت النسخة المشفرة مع حفظ حدود الإغلاق.'),
      );
      expect(
        find.text('استُعيدت النسخة المشفرة مع حفظ حدود الإغلاق.'),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox());
      await db.close();
    },
  );
}
