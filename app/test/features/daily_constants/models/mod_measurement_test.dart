import 'package:app/core/time/logical_calendar.dart';
import 'package:app/features/daily_constants/models/domain_validation.dart';
import 'package:app/features/daily_constants/models/mod_measurement.dart';
import 'package:test/test.dart';

void main() {
  group('M01–M04, SDD-02-C / AC03 (partial)', () {
    test('measurement types and comparisons are distinct and exhaustive', () {
      expect(MeasurementType.values.map((e) => e.name), [
        'boolean',
        'count',
        'duration',
        'quantity',
        'time',
        'abstinence',
      ]);
      expect(NumericComparison.values.map((e) => e.name), [
        'atLeast',
        'atMost',
        'exactly',
      ]);
      expect(TimeComparison.values.map((e) => e.name), [
        'before',
        'at',
        'after',
      ]);
      for (final binary in [
        const Measurement.boolean(),
        const Measurement.abstinence(),
      ]) {
        expect(binary.targetValue, isNull);
        expect(binary.comparison, isNull);
        expect(binary.timeTarget, isNull);
        expect(binary.unit, isNull);
      }
    });

    test(
      'count and quantity require a nonblank unit, duration is exact ms',
      () {
        const min = NumericComparison.atLeast;
        expect(Measurement.count(min, 10, unit: 'صفحات').unit, 'صفحات');
        expect(Measurement.quantity(min, 1500, unit: 'mL').unit, 'mL');
        final duration = Measurement.duration(min, 60001);
        expect(duration.type, MeasurementType.duration);
        expect(duration.targetValue, 60001);
        expect(duration.unit, isNull);
        for (final unit in ['', '  ']) {
          expect(
            () => Measurement.count(min, 1, unit: unit),
            throwsArgumentError,
          );
          expect(
            () => Measurement.quantity(min, 1, unit: unit),
            throwsArgumentError,
          );
        }
      },
    );

    test('only atMost and exactly can target zero', () {
      for (final comparison in NumericComparison.values) {
        expect(Measurement.duration(comparison, 1).comparison, comparison);
        if (comparison == NumericComparison.atLeast) {
          expect(
            () => Measurement.duration(comparison, 0),
            throwsArgumentError,
          );
        } else {
          expect(Measurement.duration(comparison, 0).targetValue, 0);
        }
      }
    });

    test('invalid inputs cannot be rounded, truncated or clamped', () {
      for (final value in [
        -1,
        1.5,
        0.001,
        double.nan,
        double.infinity,
        double.negativeInfinity,
        maxSafeInteger + 1,
        1e30,
      ]) {
        for (final comparison in NumericComparison.values) {
          expect(
            () => Measurement.duration(comparison, value),
            throwsArgumentError,
          );
          expect(
            () => Measurement.count(comparison, value, unit: 'pages'),
            throwsArgumentError,
          );
          expect(
            () => Measurement.quantity(comparison, value, unit: 'mL'),
            throwsArgumentError,
          );
        }
      }
    });

    test('2^53 - 1 is exact and adjacent unsafe numbers collapse on JS', () {
      const js = bool.fromEnvironment('dart.library.js_interop');
      final maximum = int.parse('9007199254740991');
      expect(maxSafeInteger, maximum);
      for (final value in [maximum - 1, maximum]) {
        final duration = Measurement.duration(NumericComparison.exactly, value);
        expect(duration.targetValue.toString(), value.toString());
      }
      expect(maximum - (maximum - 1), 1);
      final unsafe = maximum + 1;
      expect(unsafe == unsafe + 1, js);
      expect(
        () => Measurement.duration(NumericComparison.exactly, unsafe),
        throwsArgumentError,
      );
      expect(
        () => Measurement.duration(NumericComparison.exactly, unsafe + 1),
        throwsArgumentError,
      );
    });
  });

  group('M05–M07 / AC06 (partial)', () {
    const date = '2024-02-29';
    final t = DateTime.utc(2024, 2, 29, 5).millisecondsSinceEpoch;
    test('06:00 UTC+1 partitions the day at exact milliseconds', () {
      for (final comparison in TimeComparison.values) {
        final rule = Measurement.time(comparison, 360);
        expect(rule.type, MeasurementType.time);
        expect(rule.targetValue, isNull);
        final target = rule.timeTarget!;
        expect(target.startOn(date), t);
        for (final entry in {
          -1: TimeComparison.before,
          0: TimeComparison.at,
          1: TimeComparison.at,
          59999: TimeComparison.at,
          60000: TimeComparison.after,
          60001: TimeComparison.after,
        }.entries) {
          expect(
            target.matches(date, t + entry.key),
            comparison == entry.value,
          );
        }
      }
    });

    test('valid day edges and no spill into adjacent dates', () {
      final start = LogicalCalendar.dayStart(date);
      final end = LogicalCalendar.dayEnd(date);
      expect(TimeTarget(TimeComparison.at, 0).matches(date, start), isTrue);
      expect(
        TimeTarget(TimeComparison.at, 1439).matches(date, end - 1),
        isTrue,
      );
      expect(
        TimeTarget(TimeComparison.after, 0).matches(date, start + 60000),
        isTrue,
      );
      expect(
        TimeTarget(TimeComparison.before, 1439).matches(date, end - 60001),
        isTrue,
      );
      expect(
        () => TimeTarget(TimeComparison.before, 1).matches(date, start - 1),
        throwsArgumentError,
      );
      expect(
        () => TimeTarget(TimeComparison.after, 1).matches(date, end),
        throwsArgumentError,
      );
    });

    test('out-of-range and impossible targets fail at construction', () {
      expect(() => Measurement.time(TimeComparison.at, -1), throwsRangeError);
      expect(() => Measurement.time(TimeComparison.at, 1440), throwsRangeError);
      expect(
        () => Measurement.time(TimeComparison.before, 0),
        throwsArgumentError,
      );
      expect(
        () => Measurement.time(TimeComparison.after, 1439),
        throwsArgumentError,
      );
    });
  });
}
