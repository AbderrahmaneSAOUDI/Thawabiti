import 'package:app/core/time/logical_calendar.dart';

import 'domain_validation.dart';

/// E04. An excuse can coexist with a record for the same constant and date.
final class DailyExcuse {
  DailyExcuse({
    required this.constantId,
    required this.logicalDate,
    required this.recordedAt,
    required this.updatedAt,
    this.reason,
  }) {
    LogicalCalendar.checkInstant(recordedAt);
    LogicalCalendar.checkInstant(updatedAt);
    checkConstantId(constantId);
    if (recordedAt < LogicalCalendar.dayStart(logicalDate)) {
      throw ArgumentError('Cannot record a future excuse.');
    }
  }

  final String constantId;
  final String logicalDate;
  final String? reason;
  final int recordedAt;
  final int updatedAt;
}
