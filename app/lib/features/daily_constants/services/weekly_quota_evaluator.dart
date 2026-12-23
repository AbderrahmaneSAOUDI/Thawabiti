import '../models/mod_daily_excuse.dart';
import '../models/mod_daily_record.dart';
import 'completion_evaluator.dart';
import 'schedule_resolver.dart';

final class WeeklyQuotaEvaluation {
  const WeeklyQuotaEvaluation({
    required this.status,
    required this.originalQuota,
    required this.eligibleDays,
    required this.completedDays,
    required this.effectiveQuota,
    required this.isFinal,
  });
  final ObligationStatus? status;
  final int originalQuota;
  final int eligibleDays;
  final int completedDays;

  /// Provisional while the week remains open.
  final int effectiveQuota;
  final bool isFinal;
  bool get officialCredit => isFinal && status == ObligationStatus.completed;
}

final class WeeklyQuotaEvaluator {
  const WeeklyQuotaEvaluator();

  WeeklyQuotaEvaluation? evaluate(
    ScheduledWeek week, {
    Map<String, DailyRecord> records = const {},
    Map<String, DailyExcuse> excuses = const {},
  }) {
    if (week.isFuture) return null;
    final version = week.quotaVersion;
    if (version == null) return null;
    final quota = version.recurrence.weeklyQuota!;
    var eligible = 0;
    var completed = 0;
    var excused = false;
    for (final day in week.quotaDays) {
      if (!day.structurallyEligible) continue;
      if (day.isProjection) {
        eligible++;
        continue;
      }
      final result = const CompletionEvaluator().evaluate(
        day,
        record: records[day.date],
        excuse: excuses[day.date],
      );
      if (result.excuseEffective) {
        excused = true;
      } else {
        eligible++;
        if (result.status == ObligationStatus.completed) completed++;
      }
    }
    final effective = quota < eligible ? quota : eligible;
    final status = !week.isClosed
        ? ObligationStatus.pending
        : eligible == 0
        ? (excused ? ObligationStatus.excused : null)
        : completed >= effective
        ? ObligationStatus.completed
        : ObligationStatus.missed;
    return WeeklyQuotaEvaluation(
      status: status,
      originalQuota: quota,
      eligibleDays: eligible,
      completedDays: completed,
      effectiveQuota: effective,
      isFinal: week.isClosed,
    );
  }
}
