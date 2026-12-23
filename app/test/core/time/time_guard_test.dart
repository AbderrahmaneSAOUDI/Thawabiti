import 'package:app/core/time/clock.dart';
import 'package:app/core/time/logical_calendar.dart';
import 'package:app/core/time/mod_time_checkpoint.dart';
import 'package:app/core/time/time_guard.dart';
import 'package:test/test.dart';

final class FixedClock implements Clock {
  const FixedClock(this.instant);
  final int instant;

  @override
  int nowUtcMs() => instant;
}

void main() {
  group('T04–T06, A02 / AC13 (partial)', () {
    final saturday = LogicalCalendar.dayStart('2024-03-02');
    const friday = '2024-03-01';

    test('one injected reading proposes only the last boundary', () {
      final Clock clock = FixedClock(saturday - 1);
      final first = TimeGuard.check(clock.nowUtcMs());
      expect(first.trustedNow, saturday - 1);
      expect(
        first.checkpoint.acceptedThrough,
        LogicalCalendar.dayStart(friday),
      );
      expect(first.checkpoint.isDayClosed(friday), isFalse);
      expect(first.checkpoint.isWeekClosed(friday), isFalse);
      final next = TimeGuard.check(saturday, previous: first.checkpoint);
      expect(next.checkpoint.acceptedThrough, saturday);
      expect(next.checkpoint.isDayClosed(friday), isTrue);
      expect(next.checkpoint.isWeekClosed(friday), isTrue);
      expect(next.checkpoint.isDayClosed('2024-03-02'), isFalse);
    });

    test(
      'rollback never reopens, advances or replaces an accepted boundary',
      () {
        final checkpoint = TimeCheckpoint(saturday);
        for (final earlier in [
          saturday - 1,
          LogicalCalendar.dayStart('2023-12-01'),
        ]) {
          final rollback = TimeGuard.check(earlier, previous: checkpoint);
          expect(rollback.hasContradiction, isTrue);
          expect(rollback.observedAt, earlier);
          expect(rollback.trustedNow, isNull);
          expect(rollback.checkpoint, same(checkpoint));
          expect(rollback.checkpoint.isDayClosed(friday), isTrue);
          expect(rollback.checkpoint.isWeekClosed(friday), isTrue);
        }
        final restored = TimeGuard.check(saturday, previous: checkpoint);
        expect(restored.trustedNow, saturday);
        expect(restored.hasContradiction, isFalse);
        expect(restored.checkpoint, same(checkpoint));
      },
    );

    test('within-day movements do not imply a known contradiction', () {
      final check = TimeGuard.check(saturday + 5000);
      final earlier = TimeGuard.check(saturday + 1, previous: check.checkpoint);
      expect(earlier.trustedNow, saturday + 1);
      expect(earlier.checkpoint, same(check.checkpoint));
    });

    test(
      'a long absence advances one checkpoint without daily inputs or rows',
      () {
        final later = LogicalCalendar.dayStart('2025-01-02');
        final next = TimeGuard.check(
          later + 100,
          previous: TimeCheckpoint(saturday),
        );
        expect(next.checkpoint.acceptedThrough, later);
        expect(next.checkpoint.isDayClosed('2025-01-01'), isTrue);
        expect(next.checkpoint.isWeekClosed('2025-01-01'), isFalse);
        expect(next.checkpoint.isWeekClosed(friday), isTrue);
        expect(next.trustedNow, later + 100);
      },
    );

    test('singleton rejects arbitrary readings between midnights', () {
      expect(TimeCheckpoint.id, 1);
      expect(() => TimeCheckpoint(saturday - 1), throwsArgumentError);
      expect(() => TimeCheckpoint(saturday + 1), throwsArgumentError);
    });

    test('logicalDate is null only when a clock contradiction exists', () {
      final ok = TimeGuard.check(saturday + 5);
      expect(ok.logicalDate, '2024-03-02');
      final bad = TimeGuard.check(saturday - 1, previous: ok.checkpoint);
      expect(bad.hasContradiction, isTrue);
      expect(bad.logicalDate, isNull);
    });
  });
}
