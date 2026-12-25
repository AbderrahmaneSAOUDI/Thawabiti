import 'package:app/core/database/local_database.dart';
import 'package:app/core/localization/generated/app_localizations.dart';
import 'package:app/features/auth/models/mod_owner_binding.dart';
import 'package:app/features/auth/screens/s_owner_setup.dart';
import 'package:app/features/auth/services/device_init_service.dart';
import 'package:app/features/auth/services/device_onboarding_service.dart';
import 'package:app/features/auth/services/owner_auth_service.dart';
import 'package:app/features/sync/models/mod_sync.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../daily_constants/repositories/fixtures.dart';
import '../sync/sync_engine_test.dart';
import 'owner_auth_service_test.dart';

void main() {
  test('onboarding bootstraps empty cloud and binds owner locally', () async {
    final db = await LocalDatabase.open(NativeDatabase.memory());
    final init = DeviceInitService(db);
    final cloud = FakeCloudRepository(serverTime: now);
    final onboarding = DeviceOnboardingService(
      auth: OwnerAuthService(FakeGateway()),
      cloud: cloud,
      init: init,
      clock: TestClock(now),
    );
    expect(
      await onboarding.signInAndInitialize(approvedOwnerUid: 'synthetic-owner'),
      OnboardingOutcome.ready,
    );
    expect(cloud.state, isNotNull);
    expect(
      await init.checkGate(
        approvedOwnerUid: 'synthetic-owner',
        clock: TestClock(now),
      ),
      DeviceInitStatus.ready,
    );
    await db.close();
  });

  test(
    'onboarding rejects unauthorized, offline, maintenance and stale cursor',
    () async {
      final db = await LocalDatabase.open(NativeDatabase.memory());
      final init = DeviceInitService(db);
      final gateway = FakeGateway()..networkUnavailable = true;
      final cloud = FakeCloudRepository(serverTime: now);
      final onboarding = DeviceOnboardingService(
        auth: OwnerAuthService(gateway),
        cloud: cloud,
        init: init,
        clock: TestClock(now),
      );

      // Offline auth fails without binding.
      gateway.uid = 'synthetic-owner';
      gateway.fail = true;
      expect(
        await onboarding.signInAndInitialize(
          approvedOwnerUid: 'synthetic-owner',
        ),
        OnboardingOutcome.failed,
      );
      gateway.fail = false;
      gateway.networkUnavailable = false;

      // Wrong account denied.
      gateway.uid = 'other-account';
      expect(
        await onboarding.signInAndInitialize(
          approvedOwnerUid: 'synthetic-owner',
        ),
        OnboardingOutcome.unauthorized,
      );

      // Maintenance active stops onboarding.
      gateway.uid = 'synthetic-owner';
      cloud.state = SyncStateSnapshot(
        activeGeneration: 'gen-1',
        cloudRevision: 3,
        minAvailableRevision: 0,
        cloudSchemaVersion: 1,
        syncProtocolVersion: 1,
        maintenanceState: MaintenanceState.restoring,
        updatedAt: now,
      );
      expect(
        await onboarding.signInAndInitialize(
          approvedOwnerUid: 'synthetic-owner',
        ),
        OnboardingOutcome.maintenanceActive,
      );

      // Retention floor > 0 demands backup recovery first.
      cloud.state = SyncStateSnapshot(
        activeGeneration: 'gen-1',
        cloudRevision: 50,
        minAvailableRevision: 10,
        cloudSchemaVersion: 1,
        syncProtocolVersion: 1,
        maintenanceState: MaintenanceState.idle,
        updatedAt: now,
      );
      expect(
        await onboarding.signInAndInitialize(
          approvedOwnerUid: 'synthetic-owner',
        ),
        OnboardingOutcome.requiresBackupRecovery,
      );
      expect(await init.loadBinding(), isNull);
      await db.close();
    },
  );

  testWidgets(
    'setup screen supports retry, ready callback and narrow Arabic RTL',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      var attempts = 0;
      var becameReady = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(
            useMaterial3: true,
            splashFactory: InkRipple.splashFactory,
          ),
          locale: const Locale('ar'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: OwnerSetupScreen(
            gateStatus: DeviceInitStatus.uninitialized,
            version: '1.30.133',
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
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(
        find.text('تسجيل الدخول عبر Google وتهيئة الجهاز'),
      );
      await tester.tap(find.text('تسجيل الدخول عبر Google وتهيئة الجهاز'));
      await tester.pumpAndSettle();
      expect(
        find.text('لا يوجد اتصال؛ حُفظت التعديلات محليًا.'),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('إعادة المحاولة'));
      expect(find.text('إعادة المحاولة'), findsOneWidget);
      expect(becameReady, isFalse);

      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      expect(becameReady, isTrue);
      expect(attempts, 2);
    },
  );
}
