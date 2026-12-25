import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../shared/widgets/c_glass_surface.dart';
import '../services/schedule_resolver.dart';
import '../services/completion_evaluator.dart';
import '../services/weekly_quota_evaluator.dart';
import '../models/mod_lifecycle_transition.dart';
import 's_today_overview.dart';
import 's_statistics_overview.dart';

/// Read-only shell for synthetic preview. It never opens a production database.
final class LocalPreviewShell extends StatefulWidget {
  const LocalPreviewShell({
    super.key,
    required this.snapshot,
    this.action,
    this.statistics = const [],
    this.dailyResults = const {},
    this.weeklyResults = const {},
  });
  final ScheduleSnapshot snapshot;
  final Widget? action;
  final List<StatisticsEntry> statistics;
  final Map<String, DailyEvaluation> dailyResults;
  final Map<String, WeeklyQuotaEvaluation> weeklyResults;

  @override
  State<LocalPreviewShell> createState() => _LocalPreviewShellState();
}

final class _LocalPreviewShellState extends State<LocalPreviewShell> {
  int selected = 0;

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final noticeStyle = Theme.of(context).textTheme.bodySmall;
    final schedules = widget.snapshot.schedules.values;
    final page = switch (selected) {
      0 => TodayOverview(
        snapshot: widget.snapshot,
        dailyResults: widget.dailyResults,
        weeklyResults: widget.weeklyResults,
      ),
      1 => ListView(
        padding: const EdgeInsetsDirectional.all(20),
        children: [
          Text(
            labels.constantsTitle,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          if (schedules.isEmpty) Text(labels.noConstants),
          for (final schedule in schedules)
            GlassCard(
              child: ListTile(
                title: Text(schedule.constant.name),
                subtitle: Text(switch (widget.snapshot.time.trustedNow == null
                    ? null
                    : schedule.resolveLifecycle(
                        widget.snapshot.time.trustedNow!,
                      )) {
                  LifecycleState.active => labels.lifecycleActive,
                  LifecycleState.paused => labels.lifecyclePaused,
                  LifecycleState.archived => labels.lifecycleArchived,
                  null => labels.lifecycleUnknown,
                }),
              ),
            ),
        ],
      ),
      3 => StatisticsOverview(entries: widget.statistics),
      _ => Center(child: Text(labels.sectionInProgress)),
    };
    return GlassBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: GlassAppBar(
          title: Text(labels.appTitle),
          actions: [if (widget.action != null) widget.action!],
          toolbarHeight: scaler.scale(kToolbarHeight).clamp(kToolbarHeight, 96),
        ),
        body: Column(
          children: [
            GlassSurface(
              margin: const EdgeInsetsDirectional.fromSTEB(12, 8, 12, 0),
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 12,
                vertical: 6,
              ),
              borderRadius: BorderRadius.circular(14),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 96),
                child: SingleChildScrollView(
                  child: SizedBox(
                    width: double.infinity,
                    child: Text(
                      labels.previewNotice,
                      style: noticeStyle,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(child: page),
          ],
        ),
        bottomNavigationBar: GlassNavigationBar(
          height: scaler.scale(80).clamp(80, 112),
          selectedIndex: selected,
          onDestinationSelected: (index) => setState(() => selected = index),
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.today),
              label: labels.todayTitle,
            ),
            NavigationDestination(
              icon: const Icon(Icons.list_alt),
              label: labels.constantsTitle,
            ),
            NavigationDestination(
              icon: const Icon(Icons.history),
              label: labels.historyTitle,
            ),
            NavigationDestination(
              icon: const Icon(Icons.bar_chart),
              label: labels.statisticsTitle,
            ),
          ],
        ),
      ),
    );
  }
}
