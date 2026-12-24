import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../services/schedule_resolver.dart';

/// Read-only overview built from the same domain schedule used by recording.
final class TodayOverview extends StatelessWidget {
  const TodayOverview({super.key, required this.snapshot});
  final ScheduleSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context);
    final date = snapshot.time.logicalDate;
    if (date == null) return Center(child: Text(labels.clockWarning));
    final daily = <String>[];
    final weekly = <String>[];
    for (final schedule in snapshot.schedules.values) {
      final day = schedule.resolveDay(date);
      if (!day.structurallyEligible || day.isProjection) continue;
      (day.belongsToQuota ? weekly : daily).add(schedule.constant.name);
    }
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          labels.todayTitle,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 8),
        Text(date, textDirection: TextDirection.ltr),
        const SizedBox(height: 24),
        _Section(
          title: labels.dailySection,
          empty: labels.noDailyToday,
          names: daily,
        ),
        const SizedBox(height: 24),
        _Section(
          title: labels.weeklySection,
          empty: labels.noWeeklyToday,
          names: weekly,
        ),
      ],
    );
  }
}

final class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.empty,
    required this.names,
  });
  final String title;
  final String empty;
  final List<String> names;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      if (names.isEmpty) Text(empty),
      for (final name in names) Card(child: ListTile(title: Text(name))),
    ],
  );
}
