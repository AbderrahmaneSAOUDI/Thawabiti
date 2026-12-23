import 'mod_recurrence.dart';

/// T01–T03. Instants are UTC epoch milliseconds. Dates use fixed UTC+01:00.
abstract final class LogicalCalendar {
  static const _offset = Duration.millisecondsPerHour;
  static const _day = Duration.millisecondsPerDay;

  // Bound timestamps before arithmetic so even VM-only integers cannot wrap.
  static final _first = DateTime.utc(1).millisecondsSinceEpoch - _offset;
  static final _limit = DateTime.utc(10000).millisecondsSinceEpoch - _offset;

  static void checkInstant(int instant) {
    RangeError.checkValueInInterval(instant, _first, _limit - 1, 'instant');
  }

  static String logicalDate(int instant) {
    checkInstant(instant);
    final shifted = DateTime.fromMillisecondsSinceEpoch(
      instant + _offset,
      isUtc: true,
    );
    return shifted.toIso8601String().substring(0, 10);
  }

  // Round-trip to reject normalization such as February 30 or non-padded dates.
  static DateTime _midnightUtc(String date) {
    final midnight = date.length == 10
        ? DateTime.tryParse('${date}T00:00:00Z')
        : null;
    if (midnight == null ||
        midnight.year < 1 ||
        midnight.toIso8601String().substring(0, 10) != date) {
      throw FormatException('Expected a valid Gregorian YYYY-MM-DD date.');
    }
    return midnight;
  }

  static int dayStart(String date) =>
      _midnightUtc(date).millisecondsSinceEpoch - _offset;

  static int weekday(String date) => _midnightUtc(date).weekday;

  static String addDays(String date, int days) =>
      logicalDate(dayStart(date) + days * _day);

  static int dayEnd(String date) => dayStart(date) + _day;

  static int weekStart(String date) {
    final midnight = _midnightUtc(date);
    final elapsedDays = (midnight.weekday - DateTime.saturday) % 7;
    return midnight.millisecondsSinceEpoch - _offset - elapsedDays * _day;
  }

  static int weekEnd(String date) => weekStart(date) + 7 * _day;

  static bool isDayClosed(String date, int reference) =>
      dayEnd(date) <= reference;

  static bool isWeekClosed(String date, int reference) =>
      weekEnd(date) <= reference;

  /// V02 uses the period being replaced, regardless of the proposed schedule.
  static int nextSafeBoundary(int reference, RecurrenceType original) {
    final date = logicalDate(reference);
    return switch (original) {
      RecurrenceType.daily || RecurrenceType.specificDays => dayEnd(date),
      RecurrenceType.weeklyQuota => weekEnd(date),
    };
  }
}
