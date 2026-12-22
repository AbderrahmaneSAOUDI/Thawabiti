import 'package:app/core/time/logical_calendar.dart';

import 'domain_validation.dart';

enum LifecycleState { active, paused, archived }

/// L01–L03. Active is implicit before the first transition.
final class LifecycleTransition {
  LifecycleTransition({
    required this.constantId,
    required this.transitionNo,
    required this.targetState,
    required this.occurredAt,
    this.reason,
  }) {
    LogicalCalendar.checkInstant(occurredAt);
    checkConstantId(constantId);
    checkOrdinal(transitionNo, 'transitionNo');
  }

  final String constantId;
  final int transitionNo;
  final LifecycleState targetState;
  final int occurredAt;
  final String? reason;
}
