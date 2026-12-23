import 'package:app/core/time/logical_calendar.dart';
import 'package:app/core/time/mod_recurrence.dart';
import 'package:app/features/daily_constants/models/mod_constant_change.dart';
import 'package:app/features/daily_constants/models/mod_measurement.dart';
import 'package:test/test.dart';

import '../repositories/fixtures.dart';

void main() {
  const simple = Criteria(Measurement.boolean(), Recurrence.daily());
  test('confirmation tolerates elapsed time before a fixed boundary', () {
    final history = fixture(history: true);
    final clock = TestClock(now);
    for (final request in [
      const CreateConstant('create', 'اسم', simple),
      const ScheduleCriteria('schedule', id, simple),
      const EditFuture('edit', id, 3, simple),
      const CancelCriteria('cancel', id, 3),
    ]) {
      final before = switch (request) {
        CreateConstant() => null,
        EditFuture() || CancelCriteria() => history,
        _ => fixture(),
      };
      clock.instant = now;
      final preview = ChangePreview.plan(request, before, clock.nowUtcMs());
      clock.instant++;
      ChangePreview.plan(
        request,
        before,
        clock.nowUtcMs(),
      ).checkConfirmation(preview);
    }
  });
  test('crossing an active time target does not change cancellation', () {
    final history = fixture(
      history: true,
      measure: Measurement.time(TimeComparison.before, 1),
    );
    const cancel = CancelCriteria('cancel', id, 3);
    final preview = ChangePreview.plan(cancel, history, now);
    ChangePreview.plan(
      cancel,
      history,
      midnight + 60000,
    ).checkConfirmation(preview);
  });
  test('cancellation still checks date, constant and operation identity', () {
    final history = fixture(history: true);
    const cancel = CancelCriteria('cancel', id, 3);
    final preview = ChangePreview.plan(cancel, history, now);
    for (final plan in [
      ChangePreview.plan(cancel, history, now + Duration.millisecondsPerDay),
      ChangePreview.plan(
        const CancelCriteria('different', id, 3),
        history,
        now,
      ),
      ChangePreview.plan(
        const CancelCriteria('cancel', otherId, 3),
        fixture(key: otherId, history: true),
        now,
      ),
    ]) {
      expect(
        () => plan.checkConfirmation(preview),
        throwsA(ChangeFailure.stalePreview),
      );
    }
  });
  ChangePreview today(Measurement m, int at) => ChangePreview.plan(
    CreateConstant(
      'a',
      'اسم',
      Criteria(m, const Recurrence.daily()),
      start: const Start.today(),
    ),
    null,
    at,
  );
  for (final pair in [
    ('2024-02-28', '2024-02-29'),
    ('2024-02-29', '2024-03-01'),
    ('2026-12-31', '2027-01-01'),
    ('2026-03-29', '2026-03-30'),
    ('2026-10-25', '2026-10-26'),
  ]) {
    test('AC02 tomorrow at both ends of ${pair.$1}', () {
      final start = LogicalCalendar.dayStart(pair.$1);
      final end = LogicalCalendar.dayStart(pair.$2);
      for (final at in [start, end - 1]) {
        expect(
          ChangePreview.plan(
            const CreateConstant('op', 'اسم', simple),
            null,
            at,
          ).effectiveAt,
          end,
        );
        expect(Start.on(pair.$2).resolve(at), end);
      }
    });
  }
  test('invalid, past, today as explicit date, overflow, empty name', () {
    for (final d in [
      '2026-12-18',
      date,
      '2027-02-29',
      '2027-2-01',
      '10000-01-01',
    ]) {
      expect(
        () => ChangePreview.plan(
          CreateConstant('a', 'x', simple, start: Start.on(d)),
          null,
          now,
        ),
        throwsA(ChangeFailure.invalidInput),
      );
    }
    expect(
      () => ChangePreview.plan(
        const CreateConstant('op', 'x', simple),
        null,
        LogicalCalendar.dayStart('9999-12-31'),
      ),
      throwsA(ChangeFailure.invalidInput),
    );
    expect(
      () => ChangePreview.plan(
        const CreateConstant('op', '  ', simple),
        null,
        now,
      ),
      throwsA(ChangeFailure.invalidInput),
    );
  });
  for (final comparison in TimeComparison.values) {
    test(
      'M06 ${comparison.name} remaining opportunity intersects half-open minute',
      () {
        final measure = Measurement.time(comparison, 1);
        for (final offset in [
          59999,
          60000,
          60001,
          119999,
          120000,
          120001,
          86399999,
        ]) {
          final preview = today(measure, midnight + offset);
          expect(preview.firstActivityFrom, midnight + offset);
          expect(preview.firstDayEnd, midnight + 86400000);
          expect(preview.lacksTimeOpportunity, switch (comparison) {
            TimeComparison.before => offset >= 60000,
            TimeComparison.at => offset >= 120000,
            TimeComparison.after => false,
          });
        }
      },
    );
  }
  test(
    'today confirmation is explicit and bound to day, opportunity and criteria',
    () {
      final a = today(const Measurement.abstinence(), now);
      expect(a.fullFirstTarget && a.abstinenceForRemainder, isTrue);
      expect(
        () => a.checkConfirmation(null),
        throwsA(ChangeFailure.confirmationRequired),
      );
      today(const Measurement.abstinence(), now + 1).checkConfirmation(a);
      for (final b in [
        today(const Measurement.boolean(), now),
        today(const Measurement.abstinence(), now + 86400000),
      ]) {
        expect(
          () => b.checkConfirmation(a),
          throwsA(ChangeFailure.stalePreview),
        );
      }
      final time = Measurement.time(TimeComparison.before, 1);
      expect(
        () => today(time, midnight + 60000).checkConfirmation(today(time, now)),
        throwsA(ChangeFailure.stalePreview),
      );
    },
  );
  final patterns = [
    const Recurrence.daily(),
    Recurrence.specificDays(1),
    Recurrence.weeklyQuota(2),
  ];
  for (final old in patterns) {
    for (final next in patterns) {
      test(
        'AC10 ${old.type.name} to ${next.type.name} uses original boundary',
        () {
          final parent = fixture(recurrence: old);
          for (final day in [
            '2026-12-22',
            '2026-12-23',
            '2026-12-25',
            '2026-12-26',
          ]) {
            final at =
                LogicalCalendar.dayStart(day) +
                (day == '2026-12-25' ? 86399999 : 0);
            final plan = ChangePreview.plan(
              ScheduleCriteria(
                's',
                id,
                Criteria(const Measurement.boolean(), next),
              ),
              parent,
              at,
            );
            final weekly = old.type == RecurrenceType.weeklyQuota;
            expect(
              plan.effectiveAt,
              weekly
                  ? LogicalCalendar.dayStart(
                      day == '2026-12-26' ? '2027-01-02' : '2026-12-26',
                    )
                  : LogicalCalendar.dayEnd(day),
            );
            expect(plan.newStreakSegment, weekly != plan.proposed.weekly);
            expect(
              plan.excludesEarlierWeekDays,
              plan.proposed.weekly && !weekly && day != '2026-12-25',
            );
            expect(plan.preservesHistory && !plan.transfersProgress, isTrue);
          }
        },
      );
    }
  }
  test(
    'semantic comparison includes each measure and recurrence parameter',
    () {
      Criteria count({
        String unit = 'صفحة',
        int n = 1,
        NumericComparison cmp = NumericComparison.atLeast,
        Recurrence r = const Recurrence.daily(),
      }) => Criteria(Measurement.count(cmp, n, unit: unit), r);
      final parent = fixture();
      ChangePreview change(Criteria c) =>
          ChangePreview.plan(ScheduleCriteria('s', id, c), parent, now);
      expect(() => change(count()), throwsA(ChangeFailure.unchanged));
      expect(change(count(unit: 'كتاب')).unitChanged, isTrue);
      expect(change(count(n: 2)).targetChanged, isTrue);
      expect(
        change(count(cmp: NumericComparison.exactly)).comparisonChanged,
        isTrue,
      );
      expect(change(count(r: patterns.last)).recurrenceChanged, isTrue);
      expect(
        count(r: Recurrence.specificDays(127)).sameAs(count(r: patterns[1])),
        isFalse,
      );
      expect(
        count(r: Recurrence.weeklyQuota(7)).sameAs(count(r: patterns.last)),
        isFalse,
      );
      Criteria time(int t, TimeComparison cmp) =>
          Criteria(Measurement.time(cmp, t), patterns.first);
      expect(
        time(1, TimeComparison.at).sameAs(time(2, TimeComparison.at)),
        isFalse,
      );
      expect(
        time(1, TimeComparison.at).sameAs(time(1, TimeComparison.after)),
        isFalse,
      );
    },
  );
  test('half-open lookup survives gaps and late opens', () {
    final parent = fixture(history: true);
    final t = parent.criteriaVersions.last.effectiveAt;
    expect(parent.effectiveAt(t - 1)!.versionNo, 1);
    expect(parent.futureAt(t - 1)!.versionNo, 3);
    for (final at in [t, t + 1, t + 864000000]) {
      expect(parent.effectiveAt(at)!.versionNo, 3);
      expect(parent.futureAt(at), isNull);
    }
  });
}
