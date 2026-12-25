import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../shared/widgets/c_glass_surface.dart';
import '../services/statistics.dart';

/// Presentation data comes from existing derived statistics, not stored totals.
final class StatisticsEntry {
  const StatisticsEntry(this.name, this.statistics);
  final String name;
  final ConstantStatistics statistics;
}

final class StatisticsOverview extends StatelessWidget {
  const StatisticsOverview({super.key, this.entries = const []});
  final List<StatisticsEntry> entries;

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final percent = NumberFormat.percentPattern(locale)
      ..maximumFractionDigits = 1;
    final number = NumberFormat.decimalPattern(locale);
    final overall = deriveOverallStatistics(entries.map((e) => e.statistics));
    String rate(double? value) =>
        value == null ? labels.statisticsNoRate : percent.format(value / 100);
    return ListView(
      padding: const EdgeInsetsDirectional.all(20),
      children: [
        Text(
          labels.statisticsTitle,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 16),
        GlassCard(
          child: ListTile(
            title: Text(labels.overallRate),
            subtitle: Text(
              '${rate(overall.rate)}\n${labels.includedConstants}: ${number.format(overall.includedConstants)}',
            ),
          ),
        ),
        if (entries.isEmpty) Text(labels.statisticsNoData),
        for (final entry in entries)
          GlassCard(
            child: Padding(
              padding: const EdgeInsetsDirectional.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    '${labels.completionRate}: ${rate(entry.statistics.rate)}',
                  ),
                  Text(
                    '${labels.completedCount}: ${number.format(entry.statistics.completed)}',
                  ),
                  Text(
                    '${labels.missedCount}: ${number.format(entry.statistics.missed)}',
                  ),
                  Text(
                    '${labels.currentStreak}: ${number.format(entry.statistics.currentStreak)} ${entry.statistics.currentUnit == StreakUnit.day ? labels.daysUnit : labels.weeksUnit}',
                  ),
                  Text(
                    '${labels.longestDailyStreak}: ${number.format(entry.statistics.longestDaily)}',
                  ),
                  Text(
                    '${labels.longestWeeklyStreak}: ${number.format(entry.statistics.longestWeekly)}',
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
