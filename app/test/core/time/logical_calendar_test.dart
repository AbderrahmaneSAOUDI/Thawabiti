import 'package:app/core/time/logical_calendar.dart';
import 'package:app/core/time/mod_recurrence.dart';
import 'package:test/test.dart';

void main() {
  group('T01–T03 / AC01 (partial)', () {
    final saturday = DateTime.utc(2024, 3, 1, 23).millisecondsSinceEpoch;
    const friday = '2024-03-01';

    test('Friday ends exactly at Saturday logical midnight', () {
      expect(LogicalCalendar.logicalDate(saturday - 1), friday);
      expect(LogicalCalendar.logicalDate(saturday), '2024-03-02');
      expect(LogicalCalendar.logicalDate(saturday + 1), '2024-03-02');
      expect(LogicalCalendar.dayStart('2024-03-02'), saturday);
      expect(LogicalCalendar.dayEnd(friday), saturday);
      expect(LogicalCalendar.weekEnd(friday), saturday);
      expect(LogicalCalendar.weekStart('2024-03-02'), saturday);
      for (final offset in [-1, 0, 1]) {
        expect(
          LogicalCalendar.isDayClosed(friday, saturday + offset),
          offset >= 0,
        );
        expect(
          LogicalCalendar.isWeekClosed(friday, saturday + offset),
          offset >= 0,
        );
        expect(
          LogicalCalendar.isDayClosed('2024-03-02', saturday + offset),
          isFalse,
        );
        expect(
          LogicalCalendar.isWeekClosed('2024-03-02', saturday + offset),
          isFalse,
        );
      }
    });

    test('every day belongs to exactly one Saturday week', () {
      const day = Duration.millisecondsPerDay;
      for (var i = 0; i < 7; i++) {
        final start = saturday + i * day;
        final date = LogicalCalendar.logicalDate(start);
        expect(LogicalCalendar.dayStart(date), start);
        expect(LogicalCalendar.dayEnd(date), start + day);
        expect(LogicalCalendar.logicalDate(start + day - 1), date);
        expect(LogicalCalendar.weekStart(date), saturday);
        expect(
          LogicalCalendar.logicalDate(LogicalCalendar.weekStart(date)),
          '2024-03-02',
        );
        expect(
          LogicalCalendar.weekEnd(date),
          saturday + 168 * Duration.millisecondsPerHour,
        );
      }
    });

    test('Gregorian leap, month and year boundaries', () {
      for (final entry in {
        '2024-02-28': '2024-02-29',
        '2024-02-29': '2024-03-01',
        '2000-02-28': '2000-02-29',
        '2100-02-28': '2100-03-01',
        '2024-12-31': '2025-01-01',
        '1969-12-31': '1970-01-01',
      }.entries) {
        final end = LogicalCalendar.dayEnd(entry.key);
        expect(LogicalCalendar.logicalDate(end - 1), entry.key);
        expect(LogicalCalendar.logicalDate(end), entry.value);
        expect(LogicalCalendar.dayStart(entry.value), end);
      }
    });

    test(
      'offset and device representation cannot change UTC+1 or enable DST',
      () {
        for (final source in [
          '2024-07-01T23:00:00Z',
          '2024-07-01T16:00:00-07:00',
          '2024-07-02T08:00:00+09:00',
        ]) {
          final ms = DateTime.parse(source).toLocal().millisecondsSinceEpoch;
          expect(LogicalCalendar.logicalDate(ms), '2024-07-02');
          expect(LogicalCalendar.logicalDate(ms - 1), '2024-07-01');
        }
        for (final month in [1, 3, 7, 10, 12]) {
          final instant = DateTime.utc(2024, month, 31, 22, 30);
          expect(
            LogicalCalendar.logicalDate(instant.millisecondsSinceEpoch),
            instant.toIso8601String().substring(0, 10),
          );
        }
      },
    );

    test('timestamps must round-trip within four-digit Gregorian years', () {
      final first = LogicalCalendar.dayStart('0001-01-01');
      final last = LogicalCalendar.dayEnd('9999-12-31') - 1;
      expect(LogicalCalendar.logicalDate(first), '0001-01-01');
      expect(LogicalCalendar.logicalDate(last), '9999-12-31');
      expect(() => LogicalCalendar.logicalDate(first - 1), throwsRangeError);
      expect(() => LogicalCalendar.logicalDate(last + 1), throwsRangeError);
    });

    test('malformed or normalized dates cannot become historical keys', () {
      for (final invalid in [
        '2023-02-29',
        '2024-02-30',
        '2024-00-10',
        '2024-13-01',
        '2024-3-1',
        '20240301',
        '2024-03-01Z',
        '0000-01-01',
      ]) {
        expect(() => LogicalCalendar.dayStart(invalid), throwsFormatException);
        expect(() => LogicalCalendar.weekStart(invalid), throwsFormatException);
      }
    });
  });

  test('V02 / AC01 (partial) uses the original period even at its start', () {
    final reference = LogicalCalendar.dayStart('2024-03-02');
    for (final type in [RecurrenceType.daily, RecurrenceType.specificDays]) {
      expect(
        LogicalCalendar.nextSafeBoundary(reference, type),
        LogicalCalendar.dayStart('2024-03-03'),
      );
    }
    expect(
      LogicalCalendar.nextSafeBoundary(reference, RecurrenceType.weeklyQuota),
      LogicalCalendar.dayStart('2024-03-09'),
    );
    expect(
      LogicalCalendar.nextSafeBoundary(
        reference - 1,
        RecurrenceType.weeklyQuota,
      ),
      reference,
    );
  });

  test('weekday and addDays stay fixed to UTC+01:00 Gregorian dates', () {
    expect(LogicalCalendar.weekday('2026-12-19'), DateTime.saturday);
    expect(LogicalCalendar.weekday('2026-12-20'), DateTime.sunday);
    expect(LogicalCalendar.weekday('2026-12-21'), DateTime.monday);
    expect(LogicalCalendar.weekday('2026-12-22'), DateTime.tuesday);
    expect(LogicalCalendar.weekday('2026-12-23'), DateTime.wednesday);
    expect(LogicalCalendar.weekday('2026-12-24'), DateTime.thursday);
    expect(LogicalCalendar.weekday('2026-12-25'), DateTime.friday);
    expect(LogicalCalendar.addDays('2024-02-28', 1), '2024-02-29');
    expect(LogicalCalendar.addDays('2024-02-29', 1), '2024-03-01');
    expect(LogicalCalendar.addDays('2024-12-31', 1), '2025-01-01');
    expect(LogicalCalendar.addDays('2025-01-01', -1), '2024-12-31');
    expect(LogicalCalendar.addDays('2026-12-19', 0), '2026-12-19');
    expect(() => LogicalCalendar.addDays('9999-12-31', 1), throwsRangeError);
    expect(() => LogicalCalendar.addDays('0001-01-01', -1), throwsRangeError);
  });
}
