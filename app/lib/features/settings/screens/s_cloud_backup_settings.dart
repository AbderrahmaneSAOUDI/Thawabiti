import 'dart:convert';

import 'package:app/core/database/local_database.dart';
import 'package:app/core/localization/generated/app_localizations.dart';
import 'package:app/core/preferences/display_preferences.dart';
import 'package:app/core/time/clock.dart';
import 'package:app/features/backup/models/mod_backup.dart';
import 'package:app/features/backup/services/backup_codec.dart';
import 'package:app/features/backup/services/backup_file_picker.dart';
import 'package:app/features/backup/services/backup_service.dart';
import 'package:app/features/backup/services/restore_service.dart';
import 'package:app/features/sync/models/mod_sync.dart';
import 'package:app/features/sync/repositories/sync_store.dart';
import 'package:app/features/sync/services/sync_engine.dart';
import 'package:app/shared/widgets/c_glass_surface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

/// Secondary settings screen exposing honest sync, conflict resolution,
/// Spark cloud backups, and encrypted `.thawabiti` export/import controls.
final class CloudBackupSettings extends StatefulWidget {
  const CloudBackupSettings({
    super.key,
    required this.db,
    required this.store,
    required this.clock,
    required this.appVersion,
    required this.filePicker,
    required this.codec,
    this.approvedOwnerUid,
    this.syncEngine,
    this.backupService,
    this.restoreService,
    this.onListCloudBackups,
    this.onDataChanged,
    this.displayPreferences,
    this.onLanguageChanged,
    this.onThemeChanged,
    this.onGlassChanged,
    this.kdfParams = const Argon2Params.production(),
  });

  final LocalDatabase db;
  final SyncStore store;
  final Clock clock;
  final String appVersion;
  final BackupFilePicker filePicker;
  final BackupCodec codec;
  final String? approvedOwnerUid;
  final SyncEngine? syncEngine;
  final BackupService? backupService;
  final RestoreService? restoreService;
  final Future<List<BackupManifest>> Function()? onListCloudBackups;
  final VoidCallback? onDataChanged;
  final DisplayPreferences? displayPreferences;
  final ValueChanged<String>? onLanguageChanged;
  final ValueChanged<ThemeMode>? onThemeChanged;
  final ValueChanged<GlassLevel>? onGlassChanged;
  final Argon2Params kdfParams;

  @override
  State<CloudBackupSettings> createState() => _CloudBackupSettingsState();
}

final class _CloudBackupSettingsState extends State<CloudBackupSettings> {
  bool busy = false;
  SyncCycleResult? lastResult;
  int pendingCount = 0;
  int lastRevision = 0;
  List<OperationRow> conflicts = const [];
  List<BackupManifest> backups = const [];
  StorageUsageEstimate? storageEstimate;
  bool storageEstimateLoaded = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  static Map<String, Object?>? _asObjectMap(Object? raw) =>
      raw is Map ? Map<String, Object?>.from(raw) : null;

  Future<void> _refresh() async {
    final outbox = await widget.store.outboxOrdered();
    final rev = await widget.store.lastPulledRevision();
    List<BackupManifest> cloudList = const [];
    final loader = widget.onListCloudBackups;
    if (loader != null) {
      try {
        cloudList = (await loader()).where((b) => b.isRestorable).toList();
      } catch (_) {
        cloudList = const [];
      }
    }
    StorageUsageEstimate? estimate;
    var loadedEstimate = false;
    final backupService = widget.backupService;
    if (backupService != null) {
      try {
        final gen = (await widget.store.currentGeneration()) ?? 'local';
        final snapshot = await BackupService.captureLocalSnapshot(
          widget.db,
          sourceGeneration: gen,
          sourceRevision: rev,
          createdAt: widget.clock.nowUtcMs(),
          requireCleanOutbox: false,
        );
        estimate = await backupService.estimateStorageUsage(snapshot);
      } catch (_) {
        estimate = null;
      }
      loadedEstimate = true;
    }
    if (!mounted) return;
    setState(() {
      pendingCount = outbox.length;
      lastRevision = rev;
      conflicts = outbox
          .where((o) => o.status == SyncStatus.conflict.dbValue)
          .toList();
      backups = cloudList;
      storageEstimate = estimate;
      storageEstimateLoaded = loadedEstimate;
    });
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _syncStatusText(AppLocalizations labels) {
    final result = lastResult;
    if (result == null) {
      return widget.syncEngine == null
          ? labels.syncUnavailable
          : labels.statusPending;
    }
    return switch (result.status) {
      SyncCycleStatus.completed => labels.syncCompleted,
      SyncCycleStatus.pausedOffline => labels.syncOffline,
      SyncCycleStatus.pausedQuota => labels.syncQuotaPaused,
      SyncCycleStatus.pausedMaintenance => labels.syncMaintenance,
      SyncCycleStatus.requiresReinit => labels.syncRequiresReinit,
      SyncCycleStatus.hasConflicts => labels.syncHasConflicts,
      SyncCycleStatus.unauthenticated => labels.syncUnauthenticated,
      SyncCycleStatus.blockedClock => labels.clockWarning,
      SyncCycleStatus.alreadyRunning => labels.statusPending,
      SyncCycleStatus.failed => labels.syncFailed,
    };
  }

  String _backupErrorText(AppLocalizations labels, Object error) {
    if (error is BackupFailure) {
      return switch (error) {
        BackupFailure.wrongPassphraseOrCorrupt ||
        BackupFailure.emptyPassphrase => labels.wrongPassphraseError,
        BackupFailure.checksumMismatch => labels.checksumMismatchError,
        BackupFailure.incompatibleVersion => labels.incompatibleBackupError,
        BackupFailure.invalidSnapshotData ||
        BackupFailure.missingChunks => labels.invalidBackupDataError,
        BackupFailure.storageThresholdExceeded => labels.storageThresholdError,
        BackupFailure.pendingLocalChanges => labels.pendingChangesError,
        BackupFailure.unauthenticated => labels.syncUnauthenticated,
        BackupFailure.maintenanceActive => labels.syncMaintenance,
        _ => labels.backupFailed,
      };
    }
    return labels.backupFailed;
  }

  String _pickErrorText(AppLocalizations labels, FilePickError? error) =>
      switch (error) {
        FilePickError.tooLarge => labels.fileTooLarge,
        FilePickError.invalidEncoding => labels.invalidEncodingError,
        FilePickError.emptyFile => labels.emptyFileError,
        _ => labels.filePickFailed,
      };

  Future<void> _syncNow() async {
    final engine = widget.syncEngine;
    if (engine == null || busy) return;
    setState(() => busy = true);
    try {
      final result = await engine.synchronize(
        approvedOwnerUid: widget.approvedOwnerUid,
      );
      if (!mounted) return;
      setState(() => lastResult = result);
      await _refresh();
      if (result.pulled > 0 || result.confirmed > 0 || result.conflicts > 0) {
        widget.onDataChanged?.call();
      }
      if (!mounted) return;
      _snack(_syncStatusText(AppLocalizations.of(context)));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _resolveConflict(OperationRow row, bool keepLocal) async {
    if (busy) return;
    final labels = AppLocalizations.of(context);
    final conflictData = row.conflictData == null
        ? null
        : _asObjectMap(jsonDecode(row.conflictData!));
    final chosen = keepLocal
        ? _asObjectMap(jsonDecode(row.payload))
        : _asObjectMap(conflictData?['cloudPayload']);
    if (chosen == null) {
      _snack(labels.backupFailed);
      return;
    }
    setState(() => busy = true);
    try {
      final rev =
          (conflictData?['cloudRevision'] as num?)?.toInt() ?? lastRevision;
      final gen = await widget.store.currentGeneration();
      final knownEntityRev = gen == null
          ? null
          : await widget.store.entityRevision(gen, row.entityType, row.entityKey);
      final latestRev = knownEntityRev != null && knownEntityRev > rev
          ? knownEntityRev
          : rev;
      await widget.store.replaceWithConflictResolution(
        resolvedOperationId: row.operationId,
        newOperationId: const Uuid().v4(),
        latestKnownRevision: latestRev,
        newPayload: chosen,
        now: widget.clock.nowUtcMs(),
      );
      await _refresh();
      widget.onDataChanged?.call();
    } catch (_) {
      _snack(labels.backupFailed);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<String?> _askPassphrase(AppLocalizations labels) async {
    final value = await showDialog<String>(
      context: context,
      builder: (context) => _PassphraseDialog(labels: labels),
    );
    return value == null || value.isEmpty ? null : value;
  }

  Future<bool> _confirmDialog(
    String title,
    String body,
    String confirmLabel,
    String cancelLabel,
  ) async {
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(cancelLabel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return accepted == true;
  }

  Future<void> _createManualBackup() async {
    final service = widget.backupService;
    if (service == null || busy) return;
    final labels = AppLocalizations.of(context);
    setState(() => busy = true);
    try {
      final gen = await widget.store.currentGeneration();
      if (gen == null) {
        _snack(labels.backupFailed);
        return;
      }
      final snapshot = await BackupService.captureLocalSnapshot(
        widget.db,
        sourceGeneration: gen,
        sourceRevision: lastRevision,
        createdAt: widget.clock.nowUtcMs(),
      );
      final estimate = await service.estimateStorageUsage(snapshot);
      if (estimate == null) {
        _snack(labels.storageUsageUnavailable);
        return;
      }
      await service.createCloudBackup(
        type: BackupType.manual,
        snapshot: snapshot,
        appVersion: widget.appVersion,
        storageUtilization: estimate.ratio,
      );
      await _refresh();
      _snack(labels.backupCreated);
    } catch (error) {
      _snack(_backupErrorText(labels, error));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _runWeeklyMaintenance() async {
    final service = widget.backupService;
    if (service == null || busy) return;
    final labels = AppLocalizations.of(context);
    setState(() => busy = true);
    try {
      final gen = await widget.store.currentGeneration();
      if (gen == null) {
        _snack(labels.backupFailed);
        return;
      }
      final now = widget.clock.nowUtcMs();
      final snapshot = await BackupService.captureLocalSnapshot(
        widget.db,
        sourceGeneration: gen,
        sourceRevision: lastRevision,
        createdAt: now,
      );
      final estimate = await service.estimateStorageUsage(snapshot);
      if (estimate == null) {
        _snack(labels.weeklyMaintenanceUnavailable);
        return;
      }
      await service.runScheduledMaintenance(
        snapshot: snapshot,
        appVersion: widget.appVersion,
        nowUtcMs: now,
      );
      await _refresh();
      _snack(labels.weeklyMaintenanceDone);
    } catch (error) {
      _snack(_backupErrorText(labels, error));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _restoreCloudBackup(BackupManifest manifest) async {
    final restore = widget.restoreService;
    if (restore == null || busy) return;
    final labels = AppLocalizations.of(context);
    final confirmed = await _confirmDialog(
      labels.restoreConfirmTitle,
      labels.restoreConfirmBody,
      labels.restoreBackup,
      labels.cancel,
    );
    if (!confirmed || !mounted) return;
    setState(() => busy = true);
    try {
      final gen = await widget.store.currentGeneration();
      if (gen == null) {
        _snack(labels.backupFailed);
        return;
      }
      final current = await BackupService.captureLocalSnapshot(
        widget.db,
        sourceGeneration: gen,
        sourceRevision: lastRevision,
        createdAt: widget.clock.nowUtcMs(),
      );
      await restore.executeHistoricalCloudRestore(
        approvedOwnerUid: widget.approvedOwnerUid,
        targetBackup: manifest,
        currentConfirmedSnapshot: current,
        stagingGeneration: 'gen-${const Uuid().v4()}',
        appVersion: widget.appVersion,
        confirmed: true,
        nowUtcMs: widget.clock.nowUtcMs(),
      );
      await _refresh();
      widget.onDataChanged?.call();
      _snack(labels.importSuccess);
    } catch (error) {
      _snack(_backupErrorText(labels, error));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _exportEncrypted() async {
    if (busy) return;
    final labels = AppLocalizations.of(context);
    final passphrase = await _askPassphrase(labels);
    if (passphrase == null || !mounted) return;
    setState(() => busy = true);
    try {
      final now = widget.clock.nowUtcMs();
      final gen = (await widget.store.currentGeneration()) ?? 'local';
      final snapshot = await BackupService.captureLocalSnapshot(
        widget.db,
        sourceGeneration: gen,
        sourceRevision: lastRevision,
        createdAt: now,
        requireCleanOutbox: false,
      );
      final envelope = await widget.codec.encryptExternalExport(
        snapshot: snapshot,
        passphrase: passphrase,
        kdfParams: widget.kdfParams,
      );
      final picked = await widget.filePicker.saveEncryptedExport(
        fileName: BackupCodec.exportFilename(now),
        envelopeJson: envelope,
      );
      _snack(switch (picked.status) {
        FilePickStatus.success => labels.exportSuccess,
        FilePickStatus.cancelled => labels.filePickCancelled,
        FilePickStatus.failed => _pickErrorText(labels, picked.error),
      });
    } catch (error) {
      _snack(_backupErrorText(labels, error));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _importEncrypted() async {
    final restore = widget.restoreService;
    if (busy) return;
    final labels = AppLocalizations.of(context);
    final picked = await widget.filePicker.pickEncryptedImport();
    if (!mounted) return;
    if (picked.status == FilePickStatus.cancelled) {
      _snack(labels.filePickCancelled);
      return;
    }
    if (picked.status == FilePickStatus.failed || picked.content == null) {
      _snack(_pickErrorText(labels, picked.error));
      return;
    }
    final confirmed = await _confirmDialog(
      labels.importConfirmTitle,
      labels.importConfirmBody,
      labels.importEncrypted,
      labels.cancel,
    );
    if (!confirmed || !mounted) return;
    final passphrase = await _askPassphrase(labels);
    if (passphrase == null || !mounted) return;
    final owner = widget.approvedOwnerUid;
    if (restore == null || owner == null) {
      _snack(labels.syncUnauthenticated);
      return;
    }
    setState(() => busy = true);
    try {
      await restore.restoreFromExternalExport(
        envelopeJson: picked.content!,
        passphrase: passphrase,
        targetDb: widget.db,
        approvedOwnerUid: owner,
        newGeneration: 'gen-${const Uuid().v4()}',
        clock: widget.clock,
      );
      await _refresh();
      widget.onDataChanged?.call();
      _snack(labels.importSuccess);
    } catch (error) {
      _snack(_backupErrorText(labels, error));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context);
    final prefs = widget.displayPreferences;
    final estimate = storageEstimate;
    final backupSuspended = estimate?.isSuspended ?? false;
    return GlassBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: GlassAppBar(
          title: Text(
            prefs != null ? labels.settings : labels.cloudBackupTitle,
          ),
        ),
        body: ListView(
          padding: const EdgeInsetsDirectional.all(20),
          children: [
            if (busy) ...[
              const LinearProgressIndicator(),
              const SizedBox(height: 12),
            ],
            if (prefs != null) ...[
              GlassCard(
                padding: const EdgeInsetsDirectional.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      labels.displaySettingsSection,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: prefs.language,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: labels.languageLabel,
                      ),
                      items: [
                        DropdownMenuItem(
                          value: 'ar',
                          child: Text(labels.languageArabic),
                        ),
                        DropdownMenuItem(
                          value: 'en',
                          child: Text(labels.languageEnglish),
                        ),
                      ],
                      onChanged: widget.onLanguageChanged == null
                          ? null
                          : (value) {
                              if (value != null) {
                                widget.onLanguageChanged!(value);
                              }
                            },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<ThemeMode>(
                      initialValue: prefs.theme,
                      isExpanded: true,
                      decoration: InputDecoration(labelText: labels.theme),
                      items: [
                        DropdownMenuItem(
                          value: ThemeMode.system,
                          child: Text(labels.themeSystem),
                        ),
                        DropdownMenuItem(
                          value: ThemeMode.light,
                          child: Text(labels.themeLight),
                        ),
                        DropdownMenuItem(
                          value: ThemeMode.dark,
                          child: Text(labels.themeDark),
                        ),
                      ],
                      onChanged: widget.onThemeChanged == null
                          ? null
                          : (value) {
                              if (value != null) widget.onThemeChanged!(value);
                            },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<GlassLevel>(
                      initialValue: prefs.glass,
                      isExpanded: true,
                      decoration: InputDecoration(labelText: labels.glassLevel),
                      items: [
                        DropdownMenuItem(
                          value: GlassLevel.full,
                          child: Text(labels.glassFull),
                        ),
                        DropdownMenuItem(
                          value: GlassLevel.reduced,
                          child: Text(labels.glassReduced),
                        ),
                        DropdownMenuItem(
                          value: GlassLevel.solid,
                          child: Text(labels.glassSolid),
                        ),
                      ],
                      onChanged: widget.onGlassChanged == null
                          ? null
                          : (value) {
                              if (value != null) widget.onGlassChanged!(value);
                            },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            GlassCard(
              padding: const EdgeInsetsDirectional.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    labels.syncStatusLabel,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(_syncStatusText(labels)),
                  Text('${labels.pendingOpsCount}: $pendingCount'),
                  Text('${labels.conflictsCount}: ${conflicts.length}'),
                  Text('${labels.lastRevisionLabel}: $lastRevision'),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: busy || widget.syncEngine == null
                        ? null
                        : _syncNow,
                    icon: const Icon(Icons.sync),
                    label: Text(labels.syncNow),
                  ),
                ],
              ),
            ),
            if (conflicts.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                labels.resolveConflict,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              for (final row in conflicts)
                GlassCard(
                  padding: const EdgeInsetsDirectional.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${row.entityType} — ${row.lastError ?? ''}'),
                      Wrap(
                        spacing: 8,
                        children: [
                          TextButton(
                            onPressed: busy
                                ? null
                                : () => _resolveConflict(row, true),
                            child: Text(labels.keepLocalChoice),
                          ),
                          TextButton(
                            onPressed: busy
                                ? null
                                : () => _resolveConflict(row, false),
                            child: Text(labels.keepCloudChoice),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
            ],
            const SizedBox(height: 12),
            GlassCard(
              padding: const EdgeInsetsDirectional.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    labels.cloudBackupsSection,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (widget.backupService != null) ...[
                    const SizedBox(height: 8),
                    Text(labels.storageUsageLabel),
                    if (estimate != null) ...[
                      const SizedBox(height: 4),
                      Text('~${(estimate.ratio * 100).toStringAsFixed(1)}%'),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(
                        value: estimate.ratio.clamp(0.0, 1.0),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        labels.storageEstimateFootnote,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      if (estimate.isSuspended)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            labels.storageUsageSuspended,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        )
                      else if (estimate.isWarning)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(labels.storageUsageWarning),
                        ),
                    ] else if (storageEstimateLoaded)
                      Text(labels.storageUsageUnavailable),
                  ],
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.tonalIcon(
                        onPressed:
                            busy ||
                                widget.backupService == null ||
                                backupSuspended
                            ? null
                            : _createManualBackup,
                        icon: const Icon(Icons.cloud_upload_outlined),
                        label: Text(labels.manualCloudBackup),
                      ),
                      OutlinedButton.icon(
                        onPressed: busy || widget.backupService == null
                            ? null
                            : _runWeeklyMaintenance,
                        icon: const Icon(Icons.event_repeat_outlined),
                        label: Text(labels.weeklyMaintenanceButton),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (backups.isEmpty) Text(labels.noCloudBackups),
                  for (final backup in backups)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(backup.backupType.name),
                      subtitle: Text('rev ${backup.sourceRevision}'),
                      trailing: TextButton(
                        onPressed: busy || widget.restoreService == null
                            ? null
                            : () => _restoreCloudBackup(backup),
                        child: Text(labels.restoreBackup),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            GlassCard(
              padding: const EdgeInsetsDirectional.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    labels.externalBackupSection,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.tonalIcon(
                        onPressed: busy ? null : _exportEncrypted,
                        icon: const Icon(Icons.lock_outline),
                        label: Text(labels.exportEncrypted),
                      ),
                      OutlinedButton.icon(
                        onPressed: busy ? null : _importEncrypted,
                        icon: const Icon(Icons.file_open_outlined),
                        label: Text(labels.importEncrypted),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final class _PassphraseDialog extends StatefulWidget {
  const _PassphraseDialog({required this.labels});
  final AppLocalizations labels;

  @override
  State<_PassphraseDialog> createState() => _PassphraseDialogState();
}

final class _PassphraseDialogState extends State<_PassphraseDialog> {
  final controller = TextEditingController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.labels.passphraseLabel),
    content: TextField(
      controller: controller,
      obscureText: true,
      decoration: InputDecoration(
        labelText: widget.labels.passphraseLabel,
        helperText: widget.labels.passphraseHint,
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(widget.labels.cancel),
      ),
      TextButton(
        onPressed: () => Navigator.pop(context, controller.text),
        child: Text(widget.labels.save),
      ),
    ],
  );
}
