import 'package:app/core/database/local_database.dart';
import 'package:app/core/localization/generated/app_localizations.dart';
import 'package:app/core/localization/locale_controller.dart';
import 'package:app/core/preferences/display_preferences.dart';
import 'package:app/core/preferences/display_preferences_provider.dart';
import 'package:app/core/services/firebase_bootstrap.dart';
import 'package:app/features/auth/models/mod_owner_binding.dart';
import 'package:app/features/auth/services/google_firebase_gateway.dart';
import 'package:app/features/auth/services/owner_auth_providers.dart';
import 'package:app/features/daily_constants/repositories/daily_constants_repository.dart';
import 'package:app/features/daily_constants/repositories/repository_provider.dart';
import 'package:app/features/daily_constants/screens/s_local_workspace.dart';
import 'package:app/features/daily_constants/services/daily_constants_service.dart';
import 'package:app/features/sync/services/cloud_providers.dart';
import 'package:app/main.dart' as app;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'features/daily_constants/repositories/fixtures.dart';

void main() {
  testWidgets('starts in Arabic without Firebase and switches in place', (
    tester,
  ) async {
    tester.platformDispatcher.localeTestValue = const Locale('en');
    addTearDown(tester.platformDispatcher.clearLocaleTestValue);
    app.main();
    await tester.pumpAndSettle();

    final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(
      materialApp.supportedLocales,
      unorderedEquals(const [Locale('ar'), Locale('en')]),
    );
    final arabic = find.text('مرحبًا بك في ثوابتي');
    final context = tester.element(arabic);
    expect(Theme.of(context).useMaterial3, isTrue);
    expect(Directionality.of(context), TextDirection.rtl);
    expect(
      tester.getCenter(arabic).dx,
      tester.getCenter(find.byType(Scaffold)).dx,
    );

    final container = ProviderScope.containerOf(context, listen: false);
    final controller = container.read(localeProvider.notifier);
    controller.select(const Locale('en'));
    await tester.pumpAndSettle();

    final english = find.text('Welcome to Thawabiti');
    expect(Directionality.of(tester.element(english)), TextDirection.ltr);
    expect(arabic, findsNothing);
    expect(() => controller.select(const Locale('fr')), throwsArgumentError);
    expect(container.read(localeProvider), const Locale('en'));
    controller.select(const Locale('ar'));
    await tester.pumpAndSettle();
    expect(arabic, findsOneWidget);
  });

  testWidgets('shows the installed version alongside the greeting', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          app.appVersionProvider.overrideWith((ref) async => '4.5.6'),
        ],
        child: const app.ThawabitiApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('مرحبًا بك في ثوابتي'), findsOneWidget);
    expect(find.text('v4.5.6'), findsOneWidget);
    final context = tester.element(find.text('مرحبًا بك في ثوابتي'));
    ProviderScope.containerOf(
      context,
      listen: false,
    ).read(localeProvider.notifier).select(const Locale('en'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to Thawabiti'), findsOneWidget);
    expect(find.text('v4.5.6'), findsOneWidget);
  });

  testWidgets('production workspace stays gated until owner binding is ready', (
    tester,
  ) async {
    final db = await LocalDatabase.open(NativeDatabase.memory());
    final service = DailyConstantsService(
      DailyConstantsRepository(db),
      TestClock(now),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deviceInitGateProvider.overrideWith(
            (ref) async => DeviceInitStatus.ownerMismatch,
          ),
          dailyConstantsServiceProvider.overrideWith((ref) async => service),
          scheduleProvider.overrideWith((ref) async => null),
        ],
        child: const app.ThawabitiApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(LocalWorkspace), findsNothing);
    expect(
      find.text('الحساب المرتبط بهذا الجهاز لا يطابق المالك المعتمد.'),
      findsOneWidget,
    );

    await tester.pumpWidget(
      ProviderScope(
        key: const ValueKey('ready'),
        overrides: [
          deviceInitGateProvider.overrideWith(
            (ref) async => DeviceInitStatus.ready,
          ),
          dailyConstantsServiceProvider.overrideWith((ref) async => service),
          scheduleProvider.overrideWith((ref) async => null),
        ],
        child: const app.ThawabitiApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(LocalWorkspace), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await db.close();
  });

  testWidgets('Arabic wraps on a narrow display with large text', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(240, 480);
    tester.platformDispatcher.textScaleFactorTestValue = 3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    app.main();
    await tester.pumpAndSettle();
    final label = tester.getRect(find.text('مرحبًا بك في ثوابتي'));
    expect(label.height, greaterThan(60));
    expect(label.intersect(tester.getRect(find.byType(Scaffold))), label);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'unavailable Android Firebase plugin leaves the app usable',
    (tester) async {
      expect(await initializeFirebase(), isFalse);
      expect(
        await tester.runAsync(() => initializeFirebase(configured: true)),
        isFalse,
      );
      app.main();
      await tester.pumpAndSettle();
      expect(find.text('مرحبًا بك في ثوابتي'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
    variant: const TargetPlatformVariant(<TargetPlatform>{
      TargetPlatform.android,
    }),
  );

  testWidgets(
    'restores persisted language, theme mode, and glass level and surfaces save errors',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'display_preferences_v1': const DisplayPreferences(
          language: 'en',
          theme: ThemeMode.dark,
          glass: GlassLevel.solid,
        ).encode(),
      });
      addTearDown(() => SharedPreferences.setMockInitialValues({}));
      await tester.pumpWidget(const ProviderScope(child: app.ThawabitiApp()));
      await tester.pumpAndSettle();

      final mat = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(mat.locale, const Locale('en'));
      expect(mat.themeMode, ThemeMode.dark);
      expect(find.text('Welcome to Thawabiti'), findsOneWidget);
      expect(find.byType(BackdropFilter), findsNothing);

      // Save error displays snackbar instead of failing silently.
      final container = ProviderScope.containerOf(
        tester.element(find.text('Welcome to Thawabiti')),
        listen: false,
      );
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('err'),
          overrides: [
            displayPreferencesStoreProvider.overrideWith((ref) async => null),
          ],
          child: const app.ThawabitiApp(),
        ),
      );
      await tester.pumpAndSettle();
      final errContainer = ProviderScope.containerOf(
        tester.element(find.byType(Scaffold)),
        listen: false,
      );
      expect(
        await errContainer
            .read(displayPreferencesProvider.notifier)
            .update(const DisplayPreferences(language: 'en')),
        isFalse,
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Could not save preferences on this device.'),
        findsOneWidget,
      );
      container.invalidate(displayPreferencesStoreProvider);
    },
  );

  testWidgets(
    'CloudBackupSettingsRoute shows storageUnavailable instead of endless spinner on error',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWith((ref) async => null)],
          child: const MaterialApp(
            locale: Locale('ar'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: app.CloudBackupSettingsRoute(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(
        find.text('تعذّر فتح التخزين المحلي. أعد فتح التطبيق للمحاولة مجددًا.'),
        findsOneWidget,
      );
    },
  );

  test(
    'firestoreInstanceProvider watches firebaseInitializedProvider',
    () async {
      final container = ProviderContainer(
        overrides: [
          firebaseInitializedProvider.overrideWith((ref) async => false),
        ],
      );
      addTearDown(container.dispose);
      expect(container.read(firestoreInstanceProvider), isNull);
      await container.read(firebaseInitializedProvider.future);
      expect(container.read(firestoreInstanceProvider), isNull);
    },
  );

  test('GoogleFirebaseGateway rejects sign-in and session calls when Firebase flag is off', () async {
    final gateway = GoogleFirebaseGateway(firebaseEnabled: false);
    await expectLater(gateway.signIn(), throwsStateError);
    await expectLater(gateway.refreshSessionUid(), throwsStateError);
    await expectLater(gateway.signOut(), throwsStateError);
  });
}
