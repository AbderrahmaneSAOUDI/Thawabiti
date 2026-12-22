import 'package:app/core/time/logical_calendar.dart';
import 'package:app/core/time/mod_recurrence.dart';

import 'domain_validation.dart';
import 'mod_measurement.dart';

/// V01–V03. Keep the original measurement, unit and recurrence together.
final class CriteriaVersion {
  CriteriaVersion({
    required this.constantId,
    required this.versionNo,
    required this.measurement,
    required this.recurrence,
    required this.effectiveAt,
    required this.createdAt,
    required this.updatedAt,
  }) {
    LogicalCalendar.checkInstant(effectiveAt);
    LogicalCalendar.checkInstant(createdAt);
    LogicalCalendar.checkInstant(updatedAt);
    checkConstantId(constantId);
    checkOrdinal(versionNo, 'versionNo');
  }

  final String constantId;
  final int versionNo;
  final Measurement measurement;
  final Recurrence recurrence;
  final int effectiveAt;
  final int createdAt;
  final int updatedAt;
}
