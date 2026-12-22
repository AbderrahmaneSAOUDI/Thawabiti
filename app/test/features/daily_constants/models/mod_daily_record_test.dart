import 'package:app/core/time/logical_calendar.dart';
import 'package:app/core/time/mod_recurrence.dart';
import 'package:app/core/time/time_guard.dart';
import 'package:app/features/daily_constants/models/domain_validation.dart';
import 'package:app/features/daily_constants/models/mod_criteria_version.dart';
import 'package:app/features/daily_constants/models/mod_daily_excuse.dart';
import 'package:app/features/daily_constants/models/mod_daily_record.dart';
import 'package:app/features/daily_constants/models/mod_measurement.dart';
import 'package:test/test.dart';

void main() {
  const date = '2024-03-01';
  final start = LogicalCalendar.dayStart(date);
  final end = LogicalCalendar.dayEnd(date);
  final activation = start + 1000;
  final recorded = start + 5000;
  final count = Measurement.count(NumericComparison.atLeast, 10, unit: 'pages');
  final time = Measurement.time(TimeComparison.before, 360);

  DailyRecord record(
    Measurement measurement, {
    bool? boolean,
    num? number,
    int? occurrence,
    bool? violation,
    int? confirmation,
    int? recordedAt,
    int? updatedAt,
    String logicalDate = date,
  }) => DailyRecord(
    criteria: CriteriaVersion(
      constantId: '1da67ae6-5ae8-48b2-98d4-b699f076098e',
      versionNo: 1,
      measurement: measurement,
      recurrence: const Recurrence.daily(),
      effectiveAt: activation,
      createdAt: activation,
      updatedAt: activation,
    ),
    logicalDate: logicalDate,
    recordedAt: recordedAt ?? recorded,
    updatedAt: updatedAt ?? recorded,
    booleanValue: boolean,
    numericValue: number,
    occurredAt: occurrence,
    violationRecorded: violation,
    abstinenceConfirmedAt: confirmation,
  );

  group('M01–M04, R01–R03, E02 / AC03 (partial)', () {
    test('false and zero are explicit and do not fabricate an occurrence', () {
      final no = record(const Measurement.boolean(), boolean: false);
      final yes = record(const Measurement.boolean(), boolean: true);
      final zero = record(count, number: 0);
      expect(no.booleanValue, isFalse);
      expect(yes.booleanValue, isTrue);
      expect(no.numericValue, isNull);
      expect(zero.numericValue, 0);
      expect(zero.booleanValue, isNull);
      expect(zero.occurredAt, isNull);
      expect(() => record(const Measurement.boolean()), throwsArgumentError);
      expect(() => record(count), throwsArgumentError);
      expect(ObligationStatus.values.map((e) => e.name), [
        'pending',
        'completed',
        'missed',
        'excused',
      ]);
    });

    test('totals preserve excess, fixed units and integer precision', () {
      expect(record(count, number: 17).numericValue, 17);
      for (final measurement in [
        count,
        Measurement.duration(NumericComparison.exactly, 1001),
        Measurement.quantity(NumericComparison.atMost, 250, unit: 'mL'),
      ]) {
        final total = record(measurement, number: maxSafeInteger);
        expect(total.numericValue.toString(), '9007199254740991');
        expect(total.measurementType, measurement.type);
        for (final invalid in [
          -1,
          0.5,
          double.nan,
          double.infinity,
          double.negativeInfinity,
          maxSafeInteger + 1,
        ]) {
          expect(
            () => record(measurement, number: invalid),
            throwsArgumentError,
          );
        }
      }
    });

    test('no initial recording before effectiveness or unsafe timestamp', () {
      expect(
        () => record(count, number: 1, recordedAt: activation - 1),
        throwsArgumentError,
      );
      expect(
        () => record(count, number: 1, updatedAt: maxSafeInteger + 1),
        throwsRangeError,
      );
      expect(
        () => record(count, number: 1, confirmation: end, updatedAt: end),
        throwsArgumentError,
      );
    });

    test('mixed and unrelated fields fail across all record shapes', () {
      expect(
        () => record(count, number: 1, boolean: true),
        throwsArgumentError,
      );
      expect(
        () => record(const Measurement.boolean(), number: 0),
        throwsArgumentError,
      );
      expect(
        () => record(time, occurrence: recorded, violation: false),
        throwsArgumentError,
      );
      expect(
        () =>
            record(const Measurement.abstinence(), violation: true, number: 0),
        throwsArgumentError,
      );
    });

    test(
      'a malformed, future or pre-criteria day cannot be the record key',
      () {
        expect(
          () => record(count, number: 1, logicalDate: '2024-02-30'),
          throwsFormatException,
        );
        expect(
          () => record(count, number: 1, logicalDate: '2024-03-02'),
          throwsArgumentError,
        );
        expect(
          () => record(count, number: 1, logicalDate: '2024-02-29'),
          throwsArgumentError,
        );
      },
    );
  });

  group('T03, M07 / AC06 (partial)', () {
    test(
      'one chosen instant can differ from recording and later correction',
      () {
        final first = record(time, occurrence: activation);
        expect(first.occurredAt, activation);
        expect(first.recordedAt, recorded);
        expect(first.updatedAt, recorded);
        final corrected = record(time, occurrence: end - 1, updatedAt: end + 1);
        expect(corrected.recordedAt, first.recordedAt);
        expect(corrected.occurredAt, end - 1);
        expect(corrected.updatedAt, end + 1);
        expect(corrected.logicalDate, date);
      },
    );

    test('missing, pre-effective, out-of-day and future events fail', () {
      expect(() => record(time), throwsArgumentError);
      expect(
        () => record(time, occurrence: activation - 1),
        throwsArgumentError,
      );
      expect(() => record(time, occurrence: start - 1), throwsArgumentError);
      expect(
        () => record(time, occurrence: end, updatedAt: end),
        throwsArgumentError,
      );
      expect(() => record(time, occurrence: recorded + 1), throwsArgumentError);
      expect(record(time, occurrence: recorded).occurredAt, recorded);
    });
  });

  group('M08, E05 / AC03 (representation only)', () {
    const abstinence = Measurement.abstinence();
    test('no violation, violation and explicit final confirmation stay independent', () {
      final none = record(abstinence, violation: false);
      expect(none.violationRecorded, isFalse);
      expect(none.abstinenceConfirmedAt, isNull);
      for (final violation in [true, false]) {
        final confirmed = record(
          abstinence,
          violation: violation,
          confirmation: end,
          updatedAt: end,
        );
        expect(confirmed.violationRecorded, violation);
        expect(confirmed.abstinenceConfirmedAt, end);
      }
    });

    test('confirmation must follow closure and cannot be in the future', () {
      expect(() => record(abstinence), throwsArgumentError);
      expect(
        () => record(
          abstinence,
          violation: false,
          confirmation: end - 1,
          updatedAt: end,
        ),
        throwsArgumentError,
      );
      expect(
        () => record(
          abstinence,
          violation: true,
          confirmation: end + 1,
          updatedAt: end,
        ),
        throwsArgumentError,
      );
    });
  });

  test(
    'T05, R04, E04 / AC13 (partial) correction leaves both periods closed',
    () {
      final later = LogicalCalendar.dayStart('2026-03-01');
      final accepted = TimeGuard.check(later).checkpoint;
      final rollback = TimeGuard.check(end - 1, previous: accepted);
      expect(rollback.trustedNow, isNull);
      final original = record(count, number: 2);
      final correction = record(count, number: 12, updatedAt: later);
      final excuse = DailyExcuse(
        constantId: original.constantId,
        logicalDate: date,
        recordedAt: recorded,
        updatedAt: later,
        reason: 'travel',
      );
      expect(original.numericValue, 2);
      expect(correction.numericValue, 12);
      expect(correction.constantId, original.constantId);
      expect(correction.logicalDate, original.logicalDate);
      expect(correction.recordedAt, original.recordedAt);
      expect(correction.updatedAt, later);
      expect(excuse.logicalDate, correction.logicalDate);
      expect(excuse.reason, 'travel');
      expect(rollback.checkpoint.isDayClosed(date), isTrue);
      expect(rollback.checkpoint.isWeekClosed(date), isTrue);
      expect(rollback.checkpoint, same(accepted));
    },
  );
}
