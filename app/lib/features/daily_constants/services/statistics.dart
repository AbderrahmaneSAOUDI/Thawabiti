import '../models/mod_daily_record.dart';

/// One chronological original obligation, or a unit boundary without a result.
enum StreakUnit { day, week }

final class StatisticalObligation {
  const StatisticalObligation({
    required this.unit,
    required this.status,
    required this.isFinal,
  });
  final StreakUnit unit;
  final ObligationStatus? status;
  final bool isFinal;
}

final class ConstantStatistics {
  const ConstantStatistics({
    required this.completed,
    required this.missed,
    required this.currentUnit,
    required this.currentStreak,
    required this.longestDaily,
    required this.longestWeekly,
  });
  final int completed, missed, currentStreak, longestDaily, longestWeekly;
  final StreakUnit currentUnit;
  double? get rate =>
      completed + missed == 0 ? null : 100 * completed / (completed + missed);
}

/// Derives statistics without persisting aggregate truth. Inputs must include
/// unit changes even if their first obligation is excused or ineligible.
ConstantStatistics deriveConstantStatistics(
  Iterable<StatisticalObligation> obligations, {
  required StreakUnit currentUnit,
}) {
  var completed = 0, missed = 0, streak = 0, daily = 0, weekly = 0;
  StreakUnit? segment;
  for (final item in obligations) {
    if (segment != item.unit) {
      segment = item.unit;
      streak = 0;
    }
    if (!item.isFinal) continue;
    switch (item.status) {
      case ObligationStatus.completed:
        completed++;
        streak++;
        if (item.unit == StreakUnit.day && streak > daily) daily = streak;
        if (item.unit == StreakUnit.week && streak > weekly) weekly = streak;
      case ObligationStatus.missed:
        missed++;
        streak = 0;
      case ObligationStatus.excused:
      case ObligationStatus.pending:
      case null:
        break;
    }
  }
  return ConstantStatistics(
    completed: completed,
    missed: missed,
    currentUnit: currentUnit,
    currentStreak: segment == currentUnit ? streak : 0,
    longestDaily: daily,
    longestWeekly: weekly,
  );
}

final class OverallStatistics {
  const OverallStatistics(this.rate, this.includedConstants);
  final double? rate;
  final int includedConstants;
}

OverallStatistics deriveOverallStatistics(
  Iterable<ConstantStatistics> constants,
) {
  var sum = 0.0, count = 0;
  for (final constant in constants) {
    final rate = constant.rate;
    if (rate != null) {
      sum += rate;
      count++;
    }
  }
  return OverallStatistics(count == 0 ? null : sum / count, count);
}
