import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/localization/generated/app_localizations.dart';
import 'core/preferences/display_preferences_provider.dart';
import 'core/services/app_version.dart';
import 'core/theme/glass_theme.dart';
import 'features/auth/models/mod_owner_binding.dart';
import 'features/auth/screens/s_owner_setup.dart';
import 'features/auth/services/owner_auth_providers.dart';
import 'features/backup/services/backup_service.dart';
import 'features/daily_constants/repositories/repository_provider.dart';
import 'features/daily_constants/screens/s_local_workspace.dart';
import 'features/settings/screens/s_cloud_backup_settings.dart';
import 'features/sync/models/mod_sync.dart';
import 'features/sync/services/cloud_providers.dart';

void main() {
  runApp(const ProviderScope(child: ThawabitiApp()));
}

final appVersionProvider = FutureProvider<String?>((ref) => readAppVersion());

class ThawabitiApp extends ConsumerStatefulWidget {
  const ThawabitiApp({super.key});

  @override
  ConsumerState<ThawabitiApp> createState() => _ThawabitiAppState();
}

final class _ThawabitiAppState extends ConsumerState<ThawabitiApp> {
  final _scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();
  late final AppLifecycleListener _lifecycleListener;
  late final DisplayPreferencesController _prefsController;
  bool _autoSyncInFlight = false;
  bool _startupSyncTriggered = false;

  @override
  void initState() {
    super.initState();
    _prefsController = ref.read(displayPreferencesProvider.notifier);
    _prefsController.onSaveError = _showPreferencesSaveError;
    _lifecycleListener = AppLifecycleListener(onResume: _triggerAutoSync);
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    if (_prefsController.onSaveError == _showPreferencesSaveError) {
      _prefsController.onSaveError = null;
    }
    super.dispose();
  }

  void _showPreferencesSaveError() {
    final messenger = _scaffoldMessengerKey.currentState;
    if (messenger == null) return;
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Builder(
            builder: (context) =>
                Text(AppLocalizations.of(context).preferencesSaveError),
          ),
        ),
      );
  }

  Future<void> _triggerAutoSync() async {
    if (!mounted || _autoSyncInFlight) return;
    if (ref.read(deviceInitGateProvider).value != DeviceInitStatus.ready) {
      return;
    }
    final engine = ref.read(syncEngineProvider).value;
    final approved = ref.read(approvedOwnerUidProvider);
    if (engine == null || approved == null) return;
    _autoSyncInFlight = true;
    try {
      final result = await engine.synchronize(approvedOwnerUid: approved);
      if (!mounted) return;
      if (result.pulled > 0 || result.confirmed > 0 || result.conflicts > 0) {
        ref.invalidate(scheduleProvider);
      }
      if (result.status == SyncCycleStatus.completed) {
        await _runOpportunisticWeeklyMaintenance();
      }
    } finally {
      _autoSyncInFlight = false;
    }
  }

  Future<void> _runOpportunisticWeeklyMaintenance() async {
    final backupService = ref.read(backupServiceProvider);
    final db = ref.read(databaseProvider).value;
    final store = ref.read(syncStoreProvider).value;
    if (backupService == null || db == null || store == null) return;
    try {
      final gen = await store.currentGeneration();
      if (gen == null) return;
      final now = ref.read(clockProvider).nowUtcMs();
      final rev = await store.lastPulledRevision();
      final snapshot = await BackupService.captureLocalSnapshot(
        db,
        sourceGeneration: gen,
        sourceRevision: rev,
        createdAt: now,
      );
      await backupService.runScheduledMaintenance(
        snapshot: snapshot,
        appVersion: ref.read(appVersionProvider).value ?? '',
        nowUtcMs: now,
      );
    } catch (_) {
      // Quietly skip when pending edits exist or storage metadata is offline.
    }
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(displayPreferencesProvider);
    final locale = Locale(prefs.language);
    final storage = ref.watch(scheduleProvider);
    final gate = ref.watch(deviceInitGateProvider);
    final approvedOwner = ref.watch(approvedOwnerUidProvider);
    final service = ref.watch(dailyConstantsServiceProvider).value;
    final onboarding = ref.watch(deviceOnboardingServiceProvider).value;
    final syncEngine = ref.watch(syncEngineProvider).value;
    final version = ref.watch(appVersionProvider).value;
    final workspaceReady =
        gate.value == DeviceInitStatus.ready && service != null;

    if (workspaceReady &&
        !_startupSyncTriggered &&
        syncEngine != null &&
        approvedOwner != null) {
      _startupSyncTriggered = true;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => unawaited(_triggerAutoSync()),
      );
    }

    Widget home;
    if (workspaceReady) {
      home = Builder(
        builder: (context) => LocalWorkspace(
          service: service,
          actions: [
            IconButton(
              tooltip: AppLocalizations.of(context).settings,
              icon: const Icon(Icons.settings_outlined),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const CloudBackupSettingsRoute(),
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
          _startupSyncTriggered = false;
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
      scaffoldMessengerKey: _scaffoldMessengerKey,
      debugShowCheckedModeBanner: false,
      themeMode: prefs.theme,
      theme: buildThawabitiTheme(
        brightness: Brightness.light,
        glass: prefs.glass,
        language: locale.languageCode,
      ),
      darkTheme: buildThawabitiTheme(
        brightness: Brightness.dark,
        glass: prefs.glass,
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

final class CloudBackupSettingsRoute extends ConsumerWidget {
  const CloudBackupSettingsRoute({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final labels = AppLocalizations.of(context);
    final prefs = ref.watch(displayPreferencesProvider);
    final prefsController = ref.read(displayPreferencesProvider.notifier);
    final dbAsync = ref.watch(databaseProvider);
    final storeAsync = ref.watch(syncStoreProvider);

    Widget unavailable() => Scaffold(
      appBar: AppBar(title: Text(labels.settings)),
      body: Center(
        child: Text(labels.storageUnavailable, textAlign: TextAlign.center),
      ),
    );

    Widget loading() => Scaffold(
      appBar: AppBar(title: Text(labels.settings)),
      body: const Center(child: CircularProgressIndicator()),
    );

    return dbAsync.when(
      loading: loading,
      error: (_, _) => unavailable(),
      data: (db) {
        if (db == null) return unavailable();
        return storeAsync.when(
          loading: loading,
          error: (_, _) => unavailable(),
          data: (store) {
            if (store == null) return unavailable();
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
              displayPreferences: prefs,
              onLanguageChanged: prefsController.setLanguage,
              onThemeChanged: prefsController.setTheme,
              onGlassChanged: prefsController.setGlass,
              onDataChanged: () {
                ref.invalidate(scheduleProvider);
                ref.invalidate(deviceInitGateProvider);
              },
            );
          },
        );
      },
    );
  }
}
