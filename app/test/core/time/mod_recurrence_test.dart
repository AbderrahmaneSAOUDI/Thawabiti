import 'package:app/core/time/mod_recurrence.dart';
import 'package:test/test.dart';

void main() {
  group('S01, Q01, SDD-02-D / AC01 (calendar inputs only)', () {
    test('only the three approved recurrence configurations exist', () {
      expect(RecurrenceType.values.map((e) => e.name), [
        'daily',
        'specificDays',
        'weeklyQuota',
      ]);
      const daily = Recurrence.daily();
      expect(daily.type, RecurrenceType.daily);
      expect(daily.weekdaysMask, isNull);
      expect(daily.weeklyQuota, isNull);
    });

    test('each Dart weekday maps to its Saturday-first bit', () {
      const expected = {
        DateTime.saturday: 1,
        DateTime.sunday: 2,
        DateTime.monday: 4,
        DateTime.tuesday: 8,
        DateTime.wednesday: 16,
        DateTime.thursday: 32,
        DateTime.friday: 64,
      };
      for (final entry in expected.entries) {
        expect(Recurrence.weekdayBit(entry.key), entry.value);
      }
      for (final invalid in [0, 8]) {
        expect(() => Recurrence.weekdayBit(invalid), throwsRangeError);
      }
    });

    test('all and only nonempty seven-bit masks', () {
      for (var mask = 1; mask <= 127; mask++) {
        final days = Recurrence.specificDays(mask);
        expect(days.type, RecurrenceType.specificDays);
        expect(days.weekdaysMask, mask);
        expect(days.weeklyQuota, isNull);
      }
      for (final invalid in [-1, 0, 128, 255]) {
        expect(() => Recurrence.specificDays(invalid), throwsRangeError);
      }
    });

    test('weekly quota is an integer from one to seven', () {
      for (var quota = 1; quota <= 7; quota++) {
        final weekly = Recurrence.weeklyQuota(quota);
        expect(weekly.type, RecurrenceType.weeklyQuota);
        expect(weekly.weeklyQuota, quota);
        expect(weekly.weekdaysMask, isNull);
      }
      for (final invalid in [-1, 0, 8]) {
        expect(() => Recurrence.weeklyQuota(invalid), throwsRangeError);
      }
    });
  });
}
