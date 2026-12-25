import 'package:app/core/localization/generated/app_localizations.dart';
import 'package:app/shared/widgets/c_glass_surface.dart';
import 'package:material_ui/material_ui.dart';

import '../models/mod_owner_binding.dart';
import '../services/device_onboarding_service.dart';

/// Fail-closed onboarding screen shown only when an approved owner UID is
/// configured and the device is not yet bound and initialized.
final class OwnerSetupScreen extends StatefulWidget {
  const OwnerSetupScreen({
    super.key,
    required this.gateStatus,
    this.onInitialize,
    this.onReady,
    this.version,
  });

  final DeviceInitStatus gateStatus;
  final Future<OnboardingOutcome> Function()? onInitialize;
  final VoidCallback? onReady;
  final String? version;

  @override
  State<OwnerSetupScreen> createState() => _OwnerSetupScreenState();
}

final class _OwnerSetupScreenState extends State<OwnerSetupScreen> {
  bool busy = false;
  OnboardingOutcome? lastOutcome;

  String? _statusMessage(AppLocalizations labels) {
    if (widget.gateStatus == DeviceInitStatus.ownerMismatch) {
      return labels.ownerMismatchNotice;
    }
    if (widget.gateStatus == DeviceInitStatus.clockContradiction ||
        lastOutcome == OnboardingOutcome.clockContradiction) {
      return labels.clockWarning;
    }
    if (widget.gateStatus == DeviceInitStatus.storageUnavailable) {
      return labels.storageUnavailable;
    }
    final outcome = lastOutcome;
    if (outcome == null) {
      return widget.onInitialize == null ? labels.setupUnavailable : null;
    }
    return switch (outcome) {
      OnboardingOutcome.ready => null,
      OnboardingOutcome.unauthorized => labels.syncUnauthenticated,
      OnboardingOutcome.networkUnavailable => labels.syncOffline,
      OnboardingOutcome.maintenanceActive => labels.syncMaintenance,
      OnboardingOutcome.requiresBackupRecovery => labels.setupNeedsRecovery,
      OnboardingOutcome.clockContradiction => labels.clockWarning,
      OnboardingOutcome.failed => labels.setupFailed,
    };
  }

  Future<void> _start() async {
    final action = widget.onInitialize;
    if (action == null || busy) return;
    setState(() {
      busy = true;
      lastOutcome = null;
    });
    try {
      final outcome = await action();
      if (!mounted) return;
      if (outcome == OnboardingOutcome.ready) {
        widget.onReady?.call();
        return;
      }
      setState(() => lastOutcome = outcome);
    } catch (_) {
      if (mounted) setState(() => lastOutcome = OnboardingOutcome.failed);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context);
    final blocked =
        widget.gateStatus == DeviceInitStatus.ownerMismatch ||
        widget.gateStatus == DeviceInitStatus.clockContradiction ||
        widget.gateStatus == DeviceInitStatus.storageUnavailable;
    final message = _statusMessage(labels);
    return GlassBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: GlassAppBar(title: Text(labels.setupTitle)),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsetsDirectional.all(20),
            child: GlassCard(
              padding: const EdgeInsetsDirectional.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    labels.welcome,
                    style: Theme.of(context).textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  if (widget.version case final String v when v.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text('v$v', textDirection: TextDirection.ltr),
                  ],
                  const SizedBox(height: 12),
                  Text(labels.setupDescription, textAlign: TextAlign.center),
                  if (busy) ...[
                    const SizedBox(height: 16),
                    const LinearProgressIndicator(),
                  ],
                  if (message != null) ...[
                    const SizedBox(height: 16),
                    Text(message, textAlign: TextAlign.center),
                  ],
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: busy || blocked || widget.onInitialize == null
                        ? null
                        : _start,
                    icon: const Icon(Icons.login),
                    label: Text(
                      lastOutcome != null &&
                              lastOutcome != OnboardingOutcome.ready
                          ? labels.setupRetryButton
                          : labels.setupSignInButton,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
