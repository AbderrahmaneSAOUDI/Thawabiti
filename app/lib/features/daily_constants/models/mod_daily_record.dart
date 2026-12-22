import 'package:app/core/time/logical_calendar.dart';

import 'domain_validation.dart';
import 'mod_criteria_version.dart';
import 'mod_measurement.dart';

/// E02. Only an eligible obligation can have a status.
enum ObligationStatus { pending, completed, missed, excused }

/// R01–R04. Absence is represented by no record. The caller supplies the
/// original criteria for this date, including when correcting an old fact.
final class DailyRecord {
  DailyRecord({
    required CriteriaVersion criteria,
    required this.logicalDate,
    required this.recordedAt,
    required this.updatedAt,
    this.booleanValue,
    num? numericValue,
    this.occurredAt,
    this.violationRecorded,
    this.abstinenceConfirmedAt,
  }) : constantId = criteria.constantId,
       measurementType = criteria.measurement.type,
       numericValue = numericValue == null
           ? null
           : measurementInteger(numericValue) {
    LogicalCalendar.checkInstant(recordedAt);
    LogicalCalendar.checkInstant(updatedAt);
    final start = LogicalCalendar.dayStart(logicalDate);
    final end = LogicalCalendar.dayEnd(logicalDate);
    if (recordedAt < start ||
        recordedAt < criteria.effectiveAt ||
        criteria.effectiveAt >= end) {
      throw ArgumentError(
        'The record predates its day or applicable criteria.',
      );
    }
    // Exactly one primary fact. A confirmation can accompany only abstinence.
    final facts = [booleanValue, numericValue, occurredAt, violationRecorded];
    if (facts.nonNulls.length != 1 ||
        (abstinenceConfirmedAt != null && violationRecorded == null)) {
      throw ArgumentError('Expected one measurement for this record.');
    }

    final occurrence = occurredAt;
    final confirmation = abstinenceConfirmedAt;
    final valid = switch (measurementType) {
      MeasurementType.boolean => booleanValue != null,
      MeasurementType.count ||
      MeasurementType.duration ||
      MeasurementType.quantity => numericValue != null,
      MeasurementType.time =>
        occurrence != null &&
            occurrence >= start &&
            occurrence < end &&
            occurrence >= criteria.effectiveAt &&
            occurrence <= updatedAt,
      MeasurementType.abstinence =>
        violationRecorded != null &&
            (confirmation == null ||
                (confirmation >= end && confirmation <= updatedAt)),
    };
    if (!valid) {
      throw ArgumentError(
        'Invalid record for the original measurement and day.',
      );
    }
  }

  final String constantId;
  final String logicalDate;
  final MeasurementType measurementType;
  final bool? booleanValue;
  final int? numericValue;
  final int? occurredAt;
  final bool? violationRecorded;
  final int? abstinenceConfirmedAt;
  final int recordedAt;
  final int updatedAt;
}
