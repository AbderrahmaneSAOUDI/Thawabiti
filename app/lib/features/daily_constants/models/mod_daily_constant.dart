import 'package:app/core/time/logical_calendar.dart';

import 'domain_validation.dart';
import 'mod_criteria_version.dart';

/// SDD-01. Supply the history in version order. Cancelled numbers may leave gaps.
final class DailyConstant {
  DailyConstant({
    required this.id,
    required this.name,
    this.description,
    this.colorKey,
    this.iconKey,
    required this.activationAt,
    required this.lastVersionNo,
    required this.createdAt,
    required this.updatedAt,
    required List<CriteriaVersion> criteriaVersions,
  }) : criteriaVersions = List.unmodifiable(criteriaVersions) {
    LogicalCalendar.checkInstant(activationAt);
    LogicalCalendar.checkInstant(createdAt);
    LogicalCalendar.checkInstant(updatedAt);
    checkConstantId(id);
    checkOrdinal(lastVersionNo, 'lastVersionNo');
    if (name.trim().isEmpty || activationAt < createdAt) {
      throw ArgumentError(
        'Expected a name and activation at or after creation.',
      );
    }
    if (this.criteriaVersions.isEmpty ||
        this.criteriaVersions.first.versionNo != 1) {
      throw ArgumentError('Criteria history must begin with version 1.');
    }
    CriteriaVersion? previous;
    for (final version in this.criteriaVersions) {
      if (version.constantId != id || version.versionNo > lastVersionNo) {
        throw ArgumentError(
          'Criteria version does not belong to this history.',
        );
      }
      if (previous != null &&
          (version.versionNo <= previous.versionNo ||
              version.effectiveAt <= previous.effectiveAt)) {
        throw ArgumentError(
          'Version numbers and effective times must increase.',
        );
      }
      previous = version;
    }
  }

  final String id;
  final String name;
  final String? description;
  final String? colorKey;
  final String? iconKey;
  final int activationAt;

  /// Highest number issued, including any subsequently cancelled change.
  final int lastVersionNo;
  final int createdAt;
  final int updatedAt;
  final List<CriteriaVersion> criteriaVersions;
}
