import 'logical_calendar.dart';

/// SDD-02-E. The exclusive end of the most recently closed logical day.
final class TimeCheckpoint {
  TimeCheckpoint(this.acceptedThrough) {
    final date = LogicalCalendar.logicalDate(acceptedThrough);
    if (LogicalCalendar.dayStart(date) != acceptedThrough) {
      throw ArgumentError('The closure boundary must be logical midnight.');
    }
  }

  static const id = 1;
  final int acceptedThrough;

  bool isDayClosed(String date) =>
      LogicalCalendar.isDayClosed(date, acceptedThrough);

  bool isWeekClosed(String date) =>
      LogicalCalendar.isWeekClosed(date, acceptedThrough);
}
