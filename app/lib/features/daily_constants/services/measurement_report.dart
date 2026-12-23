import '../models/mod_criteria_version.dart';
import '../models/mod_daily_record.dart';
import 'completion_evaluator.dart';
import 'weekly_quota_evaluator.dart';

/// Original daily measurements are kept separate, including their units.
final class MeasurementReportDay {
  const MeasurementReportDay({
    required this.date,
    required this.criteria,
    required this.record,
    required this.evaluation,
    required this.hasSavedExcuse,
  });
  final String date;
  final CriteriaVersion criteria;
  final DailyRecord? record;
  final DailyEvaluation evaluation;
  final bool hasSavedExcuse;
}

final class MeasurementReportWeek {
  const MeasurementReportWeek(this.friday, this.evaluation);
  final String friday;
  final WeeklyQuotaEvaluation evaluation;
}

final class MeasurementReport {
  MeasurementReport(
    List<MeasurementReportDay> days,
    List<MeasurementReportWeek> weeks,
    this.currentWeek,
  ) : days = List.unmodifiable(days),
      weeks = List.unmodifiable(weeks);
  final List<MeasurementReportDay> days;
  final List<MeasurementReportWeek> weeks;

  /// Open quota progress is separate from final weekly results.
  final MeasurementReportWeek? currentWeek;
  int get savedExcuses => days.where((day) => day.hasSavedExcuse).length;
  int get effectiveExcuses =>
      days.where((day) => day.evaluation.excuseEffective).length;
}
