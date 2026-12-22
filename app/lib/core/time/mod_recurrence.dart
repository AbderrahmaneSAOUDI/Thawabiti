enum RecurrenceType { daily, specificDays, weeklyQuota }

/// S01 and SDD-02-D. A configuration carries only its own parameter.
final class Recurrence {
  const Recurrence.daily()
    : type = RecurrenceType.daily,
      weekdaysMask = null,
      weeklyQuota = null;

  Recurrence.specificDays(int mask)
    : type = RecurrenceType.specificDays,
      weekdaysMask = RangeError.checkValueInInterval(mask, 1, 127, 'mask'),
      weeklyQuota = null;

  Recurrence.weeklyQuota(int quota)
    : type = RecurrenceType.weeklyQuota,
      weekdaysMask = null,
      weeklyQuota = RangeError.checkValueInInterval(quota, 1, 7, 'quota');

  final RecurrenceType type;
  final int? weekdaysMask;
  final int? weeklyQuota;

  /// Convert Dart's Monday = 1 through Sunday = 7 to Saturday-first bits.
  static int weekdayBit(int weekday) {
    RangeError.checkValueInInterval(weekday, DateTime.monday, DateTime.sunday);
    return 1 << ((weekday - DateTime.saturday) % 7);
  }
}
