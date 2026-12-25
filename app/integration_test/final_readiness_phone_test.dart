import 'dart:io';

import 'package:app/core/database/local_database.dart';
import 'package:app/core/database/local_outbox.dart';
import 'package:app/core/localization/generated/app_localizations.dart';
import 'package:app/core/preferences/display_preferences.dart';
import 'package:app/core/preferences/display_preferences_provider.dart';
import 'package:app/core/theme/glass_theme.dart';
import 'package:app/features/auth/models/mod_owner_binding.dart';
import 'package:app/features/auth/screens/s_owner_setup.dart';
import 'package:app/features/auth/services/device_init_service.dart';
import 'package:app/features/auth/services/device_onboarding_service.dart';
import 'package:app/features/daily_constants/repositories/daily_constants_repository.dart';
import 'package:app/features/daily_constants/screens/s_local_workspace.dart';
import 'package:app/features/daily_constants/services/daily_constants_service.dart';
import 'package:app/features/backup/services/backup_codec.dart';
import 'package:app/features/backup/services/backup_file_picker.dart';
import 'package:app/features/settings/screens/s_cloud_backup_settings.dart';
import 'package:app/features/sync/repositories/sync_store.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/features/daily_constants/repositories/fixtures.dart';

final class _InMemoryFilePicker implements BackupFilePicker {
  String? savedFileName;
  String? savedEnvelope;

  @override
  Future<ExportPickResult> saveEncryptedExport({
    required String fileName,
    required String envelopeJson,
  }) async {
    savedFileName = fileName;
    savedEnvelope = envelopeJson;
    return ExportPickResult(
      status: FilePickStatus.success,
      uri: Uri.parse('file:///synthetic/$fileName'),
    );
  }

  @override
  Future<ImportPickResult> pickEncryptedImport() async =>
      const ImportPickResult(status: FilePickStatus.cancelled);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'isolated Android readiness check: setup, preferences, glass, nav, recording, encrypted export',
    (tester) async {
      final root = await getApplicationSupportDirectory();
      final sandbox = await root.createTemp('final-readiness-');
      addTearDown(() => sandbox.delete(recursive: true));

      // 1. OwnerSetupScreen renders cleanly in Arabic RTL and handles retry -> ready.
      var attempts = 0;
      var becameReady = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildThawabitiTheme(
            brightness: Brightness.light,
            glass: GlassLevel.full,
            language: 'ar',
          ),
          locale: const Locale('ar'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: OwnerSetupScreen(
            gateStatus: DeviceInitStatus.uninitialized,
            version: '1.30.136',
            onInitialize: () async {
              attempts++;
              return attempts == 1
                  ? OnboardingOutcome.networkUnavailable
                  : OnboardingOutcome.ready;
            },
            onReady: () => becameReady = true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('تسجيل الدخول عبر Google وتهيئة الجهاز'));
      await tester.pumpAndSettle();
      expect(
        find.text('لا يوجد اتصال؛ حُفظت التعديلات محليًا.'),
        findsOneWidget,
      );
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      expect(becameReady, isTrue);

      // 2. DisplayPreferences persist across reloads on Android SharedPreferences.
      final prefs = await SharedPreferences.getInstance();
      final store = DisplayPreferencesStore(prefs);
      await store.save(
        const DisplayPreferences(
          language: 'en',
          theme: ThemeMode.dark,
          glass: GlassLevel.solid,
        ),
      );
      final reloaded = DisplayPreferencesStore(prefs).load();
      expect(reloaded.language, 'en');
      expect(reloaded.theme, ThemeMode.dark);
      expect(reloaded.glass, GlassLevel.solid);
      await store.save(const DisplayPreferences());

      // 3. GlassLevel matrix + Arabic/English + navigation + recording/correction + SQLite persistence.
      final file = File('${sandbox.path}/readiness.sqlite');
      Future<LocalDatabase> open() =>
          LocalDatabase.open(NativeDatabase.createInBackground(file));
      var db = await open();
      await DeviceInitService(db).bindAndInitialize(
        approvedOwnerUid: 'synthetic-owner',
        generation: 'gen-1',
        initialRevision: 0,
        clock: TestClock(now),
      );
      var repo = DailyConstantsRepository(db);
      await repo.insertConstant(fixture(), LocalOperation('fixture-1'));
      var service = DailyConstantsService(repo, TestClock(now));
      final picker = _InMemoryFilePicker();

      for (final level in GlassLevel.values) {
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              locale: const Locale('ar'),
              themeMode: level == GlassLevel.reduced
                  ? ThemeMode.dark
                  : ThemeMode.light,
              theme: buildThawabitiTheme(
                brightness: Brightness.light,
                glass: level,
                language: 'ar',
              ),
              darkTheme: buildThawabitiTheme(
                brightness: Brightness.dark,
                glass: level,
                language: 'ar',
              ),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: LocalWorkspace(service: service),
            ),
          ),
        );
        await tester.pumpAndSettle();
        if (level == GlassLevel.solid) {
          expect(find.byType(BackdropFilter), findsNothing);
        }
        expect(tester.takeException(), isNull);
      }

      // Record value and correct it, reopen SQLite, confirm persistence.
      await tester.tap(find.text('قراءة تجريبية'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '2');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      await tester.tap(find.text('حفظ'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('قراءة تجريبية'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '4');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      await tester.tap(find.text('حفظ'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('السجل').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('4'), findsWidgets);

      await tester.pumpWidget(const SizedBox());
      await db.close();
      db = await open();
      repo = DailyConstantsRepository(db);
      final syncStore = SyncStore(db, repo);

      // 4. Encrypted export via CloudBackupSettings on device CPU (Argon2id prod params).
      final sw = Stopwatch()..start();
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          theme: buildThawabitiTheme(
            brightness: Brightness.light,
            glass: GlassLevel.full,
            language: 'en',
          ),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: CloudBackupSettings(
            db: db,
            store: syncStore,
            clock: TestClock(now),
            appVersion: '1.30.136',
            filePicker: picker,
            codec: BackupCodec(),
            displayPreferences: const DisplayPreferences(language: 'en'),
            onLanguageChanged: (_) {},
            onThemeChanged: (_) {},
            onGlassChanged: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Export encrypted file'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Export encrypted file'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'synthetic-phone-pw');
      await tester.tap(find.text('Save'));
      for (
        var i = 0;
        i < 80 && find.text('Encrypted backup saved.').evaluate().isEmpty;
        i++
      ) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        await tester.pump();
      }
      sw.stop();
      expect(find.text('Encrypted backup saved.'), findsOneWidget);
      expect(picker.savedFileName, endsWith('.thawabiti'));
      expect(picker.savedEnvelope, isNotNull);
      expect(picker.savedEnvelope, isNot(contains('synthetic-phone-pw')));
      debugPrint('PHONE_EXPORT_ARGON2_MS=${sw.elapsedMilliseconds}');

      await tester.pumpWidget(const SizedBox());
      await db.close();
      final container = ProviderContainer();
      addTearDown(container.dispose);
      expect(container.read(displayPreferencesProvider).language, 'ar');
    },
  );
}
