import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart' show NumberFormat;

import '../../../core/localization/generated/app_localizations.dart';
import '../../../shared/widgets/c_glass_surface.dart';
import '../services/schedule_resolver.dart';
import '../widgets/c_constant_icon.dart';
import '../services/completion_evaluator.dart';
import '../services/weekly_quota_evaluator.dart';
import '../models/mod_daily_record.dart';
import '../models/mod_measurement.dart';

/// Read-only overview built from the same domain schedule used by recording.
final class TodayOverview extends StatelessWidget {
  const TodayOverview({
    super.key,
    required this.snapshot,
    this.dailyResults = const {},
    this.weeklyResults = const {},
    this.onRecord,
  });
  final ScheduleSnapshot snapshot;
  final Map<String, DailyEvaluation> dailyResults;
  final Map<String, WeeklyQuotaEvaluation> weeklyResults;
  final void Function(ScheduledDay day)? onRecord;

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context);
    final date = snapshot.time.logicalDate;
    if (date == null) return Center(child: Text(labels.clockWarning));
    final daily = <_TodayItem>[];
    final weekly = <_TodayItem>[];
    for (final schedule in snapshot.schedules.values) {
      final day = schedule.resolveDay(date);
      if (!day.structurallyEligible || day.isProjection) continue;
      final item = _TodayItem(
        schedule.constant.name,
        schedule.constant.iconKey,
        schedule.constant.colorKey,
        day,
        [
              MeasurementType.boolean,
              MeasurementType.abstinence,
              MeasurementType.time,
              MeasurementType.count,
              MeasurementType.duration,
              MeasurementType.quantity,
            ].contains(day.criteria?.measurement.type)
            ? onRecord
            : null,
        day.criteria?.measurement.type,
        dailyResults[schedule.constant.id],
        weeklyResults[schedule.constant.id],
      );
      (day.belongsToQuota ? weekly : daily).add(item);
    }
    return ListView(
      padding: const EdgeInsetsDirectional.all(20),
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
          items: daily,
        ),
        const SizedBox(height: 24),
        _Section(
          title: labels.weeklySection,
          empty: labels.noWeeklyToday,
          items: weekly,
        ),
      ],
    );
  }
}

final class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.empty,
    required this.items,
  });
  final String title;
  final String empty;
  final List<_TodayItem> items;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      if (items.isEmpty) Text(empty),
      for (final item in items) _ResultCard(item: item),
    ],
  );
}

final class _TodayItem {
  const _TodayItem(
    this.name,
    this.iconKey,
    this.colorKey,
    this.day,
    this.onRecord,
    this.measurementType,
    this.daily,
    this.weekly,
  );
  final ScheduledDay day;
  final void Function(ScheduledDay)? onRecord;
  final String name;
  final String? iconKey, colorKey;
  final MeasurementType? measurementType;
  final DailyEvaluation? daily;
  final WeeklyQuotaEvaluation? weekly;
}

final class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.item});
  final _TodayItem item;

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final number = NumberFormat.decimalPattern(locale);
    final daily = item.daily;
    final weekly = item.weekly;
    String? statusText(ObligationStatus? status, bool isFinal) =>
        switch (status) {
          ObligationStatus.pending => labels.statusPending,
          ObligationStatus.completed =>
            isFinal
                ? labels.statusCompleted
                : labels.statusCompletedProvisional,
          ObligationStatus.missed => labels.statusMissed,
          ObligationStatus.excused =>
            isFinal ? labels.statusExcused : labels.statusExcusedProvisional,
          null => null,
        };
    final dayStatus = statusText(daily?.status, daily?.isFinal ?? false);
    final weekStatus = statusText(weekly?.status, weekly?.isFinal ?? false);
    final comparison = switch (daily?.comparison) {
      NumericComparison.atLeast => '≥',
      NumericComparison.atMost => '≤',
      NumericComparison.exactly => '=',
      null => null,
    };
    final unit =
        daily?.unit ??
        (item.measurementType == MeasurementType.duration
            ? labels.millisecondsUnit
            : null);
    final lines = <String>[
      if (dayStatus != null) '${labels.dailyResult}: $dayStatus',
      if (weekStatus != null) '${labels.weeklyResult}: $weekStatus',
      if (daily?.actualValue != null && daily?.targetValue != null)
        '${labels.actualAndTarget}: ${number.format(daily!.actualValue)} / ${number.format(daily.targetValue)}${unit == null ? '' : ' $unit'}${comparison == null ? '' : ' ($comparison)'}',
      if (daily?.progressRatio != null)
        '${labels.progress}: ${(NumberFormat.percentPattern(locale)..maximumFractionDigits = 1).format(daily!.progressRatio)}',
      if (weekly != null)
        '${labels.weeklyProgress}: ${number.format(weekly.completedDays)} / ${number.format(weekly.effectiveQuota)}',
      if (daily?.abstinenceWarning == true) labels.abstinenceWarning,
    ];
    return GlassCard(
      child: ListTile(
        leading: ConstantIcon(iconKey: item.iconKey, colorKey: item.colorKey),
        title: Text(item.name),
        onTap: item.onRecord == null ? null : () => item.onRecord!(item.day),
        subtitle: lines.isEmpty ? null : Text(lines.join('\n')),
      ),
    );
  }
}
