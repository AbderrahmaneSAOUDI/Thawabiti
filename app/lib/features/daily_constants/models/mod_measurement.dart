import 'package:app/core/time/logical_calendar.dart';

import 'domain_validation.dart';

enum MeasurementType { boolean, count, duration, quantity, time, abstinence }

enum NumericComparison { atLeast, atMost, exactly }

enum TimeComparison { before, at, after }

/// M01–M04. Only counts and quantities need a supplied unit.
/// Durations always use milliseconds.
final class Measurement {
  const Measurement.boolean() : this._(MeasurementType.boolean);
  const Measurement.abstinence() : this._(MeasurementType.abstinence);

  Measurement.count(
    NumericComparison comparison,
    num target, {
    required String unit,
  }) : this._numeric(MeasurementType.count, comparison, target, unit);

  Measurement.duration(NumericComparison comparison, num milliseconds)
    : this._numeric(MeasurementType.duration, comparison, milliseconds, null);

  Measurement.quantity(
    NumericComparison comparison,
    num target, {
    required String unit,
  }) : this._numeric(MeasurementType.quantity, comparison, target, unit);

  Measurement.time(TimeComparison comparison, int minute)
    : this._(MeasurementType.time, timeTarget: TimeTarget(comparison, minute));

  Measurement._numeric(
    MeasurementType type,
    NumericComparison comparison,
    num target,
    String? unit,
  ) : this._(
        type,
        comparison: comparison,
        targetValue: measurementInteger(
          target,
          minimum: comparison == NumericComparison.atLeast ? 1 : 0,
        ),
        unit: unit == null || unit.trim().isNotEmpty
            ? unit
            : throw ArgumentError('A unit is required.'),
      );

  const Measurement._(
    this.type, {
    this.comparison,
    this.targetValue,
    this.unit,
    this.timeTarget,
  });

  final MeasurementType type;
  final NumericComparison? comparison;
  final int? targetValue;
  final String? unit;
  final TimeTarget? timeTarget;
}

/// M05–M06. Compares a same-day occurrence only. First-day opportunity and
/// activation checks require separate eligibility context.
final class TimeTarget {
  TimeTarget(this.comparison, this.minute) {
    RangeError.checkValueInInterval(minute, 0, 1439, 'minute');
    if ((comparison == TimeComparison.before && minute == 0) ||
        (comparison == TimeComparison.after && minute == 1439)) {
      throw ArgumentError('No matching instant exists in a full day.');
    }
  }

  final TimeComparison comparison;
  final int minute;

  int startOn(String date) =>
      LogicalCalendar.dayStart(date) + minute * Duration.millisecondsPerMinute;

  /// Intersection with [periodStart, midnight). A valid After window
  /// always includes the final millisecond of the day.
  bool hasOpportunityFrom(int periodStart) {
    final start = startOn(LogicalCalendar.logicalDate(periodStart));
    return switch (comparison) {
      TimeComparison.before => periodStart < start,
      TimeComparison.at => periodStart < start + Duration.millisecondsPerMinute,
      TimeComparison.after => true,
    };
  }

  bool matches(String date, int occurredAt) {
    if (LogicalCalendar.logicalDate(occurredAt) != date) {
      throw ArgumentError('Occurrence must belong to the target day.');
    }
    final start = startOn(date);
    final end = start + Duration.millisecondsPerMinute;
    return switch (comparison) {
      TimeComparison.before => occurredAt < start,
      TimeComparison.at => occurredAt >= start && occurredAt < end,
      TimeComparison.after => occurredAt >= end,
    };
  }
}
