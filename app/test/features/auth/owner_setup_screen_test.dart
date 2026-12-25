import 'package:app/core/database/local_database.dart';
import 'package:app/core/database/local_outbox.dart';
import 'package:app/core/localization/generated/app_localizations.dart';
import 'package:app/features/auth/models/mod_owner_binding.dart';
import 'package:app/features/auth/screens/s_owner_setup.dart';
import 'package:app/features/auth/services/device_init_service.dart';
import 'package:app/features/auth/services/device_onboarding_service.dart';
import 'package:app/features/auth/services/owner_auth_service.dart';
import 'package:app/features/backup/models/mod_backup.dart';
import 'package:app/features/backup/services/backup_service.dart';
import 'package:app/features/daily_constants/repositories/daily_constants_repository.dart';
import 'package:app/features/sync/models/mod_sync.dart';
import 'package:app/features/sync/repositories/sync_store.dart';
import 'package:app/features/sync/services/sync_engine.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../backup/backup_and_restore_test.dart';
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

  test('onboarding loads existing cloud data, rolls back on sync failure, and recovers from backup when pruned', () async {
    // Seed cloud constant from a synthetic first device.
    final seedDb = await LocalDatabase.open(NativeDatabase.memory());
    final seedRepo = DailyConstantsRepository(seedDb);
    final seedInit = DeviceInitService(seedDb);
    final seedCloud = FakeCloudRepository(serverTime: now);
    final seedStore = SyncStore(seedDb, seedRepo);
    final seedAuth = OwnerAuthService(FakeGateway());
    await DeviceOnboardingService(
      auth: seedAuth,
      cloud: seedCloud,
      init: seedInit,
      clock: TestClock(now),
    ).signInAndInitialize(approvedOwnerUid: 'synthetic-owner');
    final seedEngine = SyncEngine(
      auth: seedAuth,
      cloud: seedCloud,
      store: seedStore,
      clock: TestClock(now),
    );
    await seedRepo.insertConstant(fixture(), LocalOperation('seed-op'));
    expect(
      (await seedEngine.synchronize(approvedOwnerUid: 'synthetic-owner'))
          .status,
      SyncCycleStatus.completed,
    );
    final snap = await BackupService.captureLocalSnapshot(
      seedDb,
      sourceGeneration: seedCloud.state!.activeGeneration,
      sourceRevision: seedCloud.state!.cloudRevision,
      createdAt: now,
    );
    await seedDb.close();

    // 1. Fail closed when cloudRevision > 0 and syncEngine is omitted.
    final db1 = await LocalDatabase.open(NativeDatabase.memory());
    final init1 = DeviceInitService(db1);
    expect(
      await DeviceOnboardingService(
        auth: seedAuth,
        cloud: seedCloud,
        init: init1,
        clock: TestClock(now),
      ).signInAndInitialize(approvedOwnerUid: 'synthetic-owner'),
      OnboardingOutcome.failed,
    );
    expect(await init1.loadBinding(), isNull);
    await db1.close();

    // 2. Roll back binding when initial sync fails offline.
    final db2 = await LocalDatabase.open(NativeDatabase.memory());
    final repo2 = DailyConstantsRepository(db2);
    final init2 = DeviceInitService(db2);
    final flakyEngine = SyncEngine(
      auth: seedAuth,
      cloud: seedCloud,
      store: SyncStore(db2, repo2),
      clock: TestClock(now),
    );
    seedCloud.failPull = true;
    expect(
      await DeviceOnboardingService(
        auth: seedAuth,
        cloud: seedCloud,
        init: init2,
        clock: TestClock(now),
        syncEngine: flakyEngine,
      ).signInAndInitialize(approvedOwnerUid: 'synthetic-owner'),
      OnboardingOutcome.networkUnavailable,
    );
    seedCloud.failPull = false;
    expect(await init2.loadBinding(), isNull);

    // 3. Successful pull populates local DB before returning ready.
    expect(
      await DeviceOnboardingService(
        auth: seedAuth,
        cloud: seedCloud,
        init: init2,
        clock: TestClock(now),
        syncEngine: flakyEngine,
      ).signInAndInitialize(approvedOwnerUid: 'synthetic-owner'),
      OnboardingOutcome.ready,
    );
    expect(await db2.select(db2.dailyConstants).get(), hasLength(1));
    await db2.close();

    // 4. Pruned history restores from latest completed backup before ready.
    final gen = seedCloud.state!.activeGeneration;
    final rev = seedCloud.state!.cloudRevision;
    seedCloud.state = SyncStateSnapshot(
      activeGeneration: gen,
      cloudRevision: rev,
      minAvailableRevision: rev,
      cloudSchemaVersion: 1,
      syncProtocolVersion: 1,
      maintenanceState: MaintenanceState.idle,
      updatedAt: now,
    );
    final backupCloud = FakeBackupCloud();
    await BackupService(backupCloud).createCloudBackup(
      type: BackupType.manual,
      snapshot: snap,
      appVersion: '1.30.135',
      storageUtilization: 0.05,
    );
    final db3 = await LocalDatabase.open(NativeDatabase.memory());
    final repo3 = DailyConstantsRepository(db3);
    final init3 = DeviceInitService(db3);
    final engine3 = SyncEngine(
      auth: seedAuth,
      cloud: seedCloud,
      store: SyncStore(db3, repo3),
      clock: TestClock(now),
    );
    expect(
      await DeviceOnboardingService(
        auth: seedAuth,
        cloud: seedCloud,
        init: init3,
        clock: TestClock(now),
        syncEngine: engine3,
        backupCloud: backupCloud,
        targetDb: db3,
      ).signInAndInitialize(approvedOwnerUid: 'synthetic-owner'),
      OnboardingOutcome.ready,
    );
    expect(await db3.select(db3.dailyConstants).get(), hasLength(1));
    await db3.close();
  });
}
