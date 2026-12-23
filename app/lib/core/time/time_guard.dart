import 'logical_calendar.dart';
import 'mod_time_checkpoint.dart';

/// T04–T06. A single local observation and its proposed checkpoint.
/// Persist the checkpoint before publishing any newly closed periods.
final class TimeGuard {
  TimeGuard._(this.observedAt, this.checkpoint);

  factory TimeGuard.check(int observedAt, {TimeCheckpoint? previous}) {
    if (previous != null && observedAt < previous.acceptedThrough) {
      return TimeGuard._(observedAt, previous);
    }
    final date = LogicalCalendar.logicalDate(observedAt);
    final boundary = LogicalCalendar.dayStart(date);
    return TimeGuard._(
      observedAt,
      previous != null && previous.acceptedThrough == boundary
          ? previous
          : TimeCheckpoint(boundary),
    );
  }

  final int observedAt;
  final TimeCheckpoint checkpoint;

  bool get hasContradiction => observedAt < checkpoint.acceptedThrough;

  /// Only operations requiring the present instant depend on this value.
  String? get logicalDate =>
      hasContradiction ? null : LogicalCalendar.logicalDate(observedAt);

  int? get trustedNow => hasContradiction ? null : observedAt;
}
