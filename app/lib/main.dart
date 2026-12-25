import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/localization/generated/app_localizations.dart';
import 'core/localization/locale_controller.dart';
import 'core/preferences/display_preferences.dart';
import 'core/services/app_version.dart';
import 'core/services/firebase_bootstrap.dart';
import 'core/theme/glass_theme.dart';
import 'features/auth/models/mod_owner_binding.dart';
import 'features/auth/screens/s_owner_setup.dart';
import 'features/auth/services/owner_auth_providers.dart';
import 'features/daily_constants/repositories/repository_provider.dart';
import 'features/daily_constants/screens/s_local_workspace.dart';
import 'features/settings/screens/s_cloud_backup_settings.dart';
import 'features/sync/services/cloud_providers.dart';

void main() {
  runApp(const ProviderScope(child: ThawabitiApp()));
  unawaited(initializeFirebase());
}

final appVersionProvider = FutureProvider<String?>((ref) => readAppVersion());

class ThawabitiApp extends ConsumerWidget {
  const ThawabitiApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);
    final storage = ref.watch(scheduleProvider);
    final gate = ref.watch(deviceInitGateProvider);
    final approvedOwner = ref.watch(approvedOwnerUidProvider);
    final service = ref.watch(dailyConstantsServiceProvider).value;
    final onboarding = ref.watch(deviceOnboardingServiceProvider).value;
    final version = ref.watch(appVersionProvider).value;
    final workspaceReady =
        gate.value == DeviceInitStatus.ready && service != null;

    Widget home;
    if (workspaceReady) {
      home = Builder(
        builder: (context) => LocalWorkspace(
          service: service,
          actions: [
            IconButton(
              tooltip: AppLocalizations.of(context).cloudBackupTitle,
              icon: const Icon(Icons.cloud_outlined),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const _CloudBackupSettingsRoute(),
                  ),
                );
              },
            ),
          ],
        ),
      );
    } else if (approvedOwner != null && gate.hasValue) {
      home = OwnerSetupScreen(
        gateStatus: gate.requireValue,
        version: version,
        onInitialize: onboarding == null
            ? null
            : () => onboarding.signInAndInitialize(
                approvedOwnerUid: approvedOwner,
              ),
        onReady: () {
          ref.invalidate(deviceInitGateProvider);
          ref.invalidate(scheduleProvider);
        },
      );
    } else {
      home = Scaffold(
        body: Center(
          child: Builder(
            builder: (context) {
              final labels = AppLocalizations.of(context);
              if (gate.value == DeviceInitStatus.ownerMismatch) {
                return Text(
                  labels.ownerMismatchNotice,
                  textAlign: TextAlign.center,
                );
              }
              if (gate.value == DeviceInitStatus.storageUnavailable) {
                return Text(
                  labels.storageUnavailable,
                  textAlign: TextAlign.center,
                );
              }
              return storage.when(
                skipLoadingOnRefresh: false,
                loading: () =>
                    Text(labels.openingStorage, textAlign: TextAlign.center),
                error: (_, _) => Text(
                  labels.storageUnavailable,
                  textAlign: TextAlign.center,
                ),
                data: (snapshot) =>
                    snapshot?.time.hasContradiction == true ||
                        gate.value == DeviceInitStatus.clockContradiction
                    ? Text(labels.clockWarning, textAlign: TextAlign.center)
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(labels.welcome, textAlign: TextAlign.center),
                          if (version case final String v)
                            Text('v$v', textDirection: TextDirection.ltr),
                        ],
                      ),
              );
            },
          ),
        ),
      );
    }

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildThawabitiTheme(
        brightness: Brightness.light,
        glass: GlassLevel.full,
        language: locale.languageCode,
      ),
      darkTheme: buildThawabitiTheme(
        brightness: Brightness.dark,
        glass: GlassLevel.full,
        language: locale.languageCode,
      ),
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      home: home,
    );
  }
}

final class _CloudBackupSettingsRoute extends ConsumerWidget {
  const _CloudBackupSettingsRoute();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final labels = AppLocalizations.of(context);
    final db = ref.watch(databaseProvider).value;
    final store = ref.watch(syncStoreProvider).value;
    if (db == null || store == null) {
      return Scaffold(
        appBar: AppBar(title: Text(labels.cloudBackupTitle)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final backupCloud = ref.watch(backupCloudRepositoryProvider);
    return CloudBackupSettings(
      db: db,
      store: store,
      clock: ref.watch(clockProvider),
      appVersion: ref.watch(appVersionProvider).value ?? '',
      filePicker: ref.watch(backupFilePickerProvider),
      codec: ref.watch(backupCodecProvider),
      approvedOwnerUid: ref.watch(approvedOwnerUidProvider),
      syncEngine: ref.watch(syncEngineProvider).value,
      backupService: ref.watch(backupServiceProvider),
      restoreService: ref.watch(restoreServiceProvider),
      onListCloudBackups: backupCloud?.listBackups,
      onDataChanged: () {
        ref.invalidate(scheduleProvider);
        ref.invalidate(deviceInitGateProvider);
      },
    );
  }
}
