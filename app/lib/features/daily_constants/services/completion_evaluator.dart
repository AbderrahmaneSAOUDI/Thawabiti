import '../models/mod_daily_excuse.dart';
import '../models/mod_daily_record.dart';
import '../models/mod_measurement.dart';
import 'schedule_resolver.dart';

/// A derived result. Ineligible and projected days have no completion status.
final class DailyEvaluation {
  const DailyEvaluation({
    required this.status,
    required this.isFinal,
    required this.excuseEffective,
    required this.abstinenceWarning,
    required this.belongsToQuota,
    this.progressRatio,
    this.actualValue,
    this.targetValue,
    this.comparison,
    this.unit,
  });
  final ObligationStatus? status;
  final bool isFinal;
  final bool excuseEffective;
  final bool abstinenceWarning;
  final bool belongsToQuota;

  /// Unrounded ratio, available only for a recorded AtLeast measurement.
  final double? progressRatio;
  final int? actualValue;
  final int? targetValue;
  final NumericComparison? comparison;
  final String? unit;
  bool get officialCredit =>
      isFinal && !belongsToQuota && status == ObligationStatus.completed;
}

final class CompletionEvaluator {
  const CompletionEvaluator();

  DailyEvaluation evaluate(
    ScheduledDay day, {
    DailyRecord? record,
    DailyExcuse? excuse,
  }) {
    if (record != null &&
        (record.constantId != day.constantId ||
            record.logicalDate != day.date ||
            record.measurementType != day.criteria?.measurement.type)) {
      throw ArgumentError('Record does not match the original day.');
    }
    if (excuse != null &&
        (excuse.constantId != day.constantId ||
            excuse.logicalDate != day.date)) {
      throw ArgumentError('Excuse does not match the original day.');
    }
    if (!day.structurallyEligible || day.isProjection) {
      return DailyEvaluation(
        status: null,
        isFinal: false,
        excuseEffective: false,
        abstinenceWarning: false,
        belongsToQuota: day.belongsToQuota,
      );
    }
    final measurement = day.criteria!.measurement;
    var matches = false;
    double? ratio;
    if (record != null) {
      switch (measurement.type) {
        case MeasurementType.boolean:
          matches = record.booleanValue == true;
        case MeasurementType.count:
        case MeasurementType.duration:
        case MeasurementType.quantity:
          final actual = record.numericValue!;
          final target = measurement.targetValue!;
          matches = switch (measurement.comparison!) {
            NumericComparison.atLeast => actual >= target,
            NumericComparison.atMost => actual <= target,
            NumericComparison.exactly => actual == target,
          };
          if (measurement.comparison == NumericComparison.atLeast) {
            ratio = actual / target;
          }
        case MeasurementType.time:
          matches = measurement.timeTarget!.matches(
            day.date,
            record.occurredAt!,
          );
        case MeasurementType.abstinence:
          matches =
              day.isClosed &&
              record.abstinenceConfirmedAt != null &&
              record.violationRecorded == false;
      }
    }
    final effective = !matches && excuse != null;
    final status = matches
        ? ObligationStatus.completed
        : effective
        ? ObligationStatus.excused
        : day.isClosed
        ? ObligationStatus.missed
        : ObligationStatus.pending;
    return DailyEvaluation(
      status: status,
      isFinal: day.isClosed,
      excuseEffective: effective,
      abstinenceWarning:
          !day.isClosed &&
          !effective &&
          measurement.type == MeasurementType.abstinence &&
          record?.violationRecorded == true,
      belongsToQuota: day.belongsToQuota,
      progressRatio: ratio,
      actualValue: record?.numericValue,
      targetValue: measurement.targetValue,
      comparison: measurement.comparison,
      unit: measurement.unit,
    );
  }
}
