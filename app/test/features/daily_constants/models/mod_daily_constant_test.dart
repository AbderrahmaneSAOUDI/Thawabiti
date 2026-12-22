import 'package:app/core/time/logical_calendar.dart';
import 'package:app/core/time/mod_recurrence.dart';
import 'package:app/features/daily_constants/models/mod_criteria_version.dart';
import 'package:app/features/daily_constants/models/mod_daily_constant.dart';
import 'package:app/features/daily_constants/models/mod_daily_excuse.dart';
import 'package:app/features/daily_constants/models/mod_lifecycle_transition.dart';
import 'package:app/features/daily_constants/models/mod_measurement.dart';
import 'package:test/test.dart';

void main() {
  const id = '7daf5f1e-bfe2-4214-b512-49f7c520498d';
  const otherId = '35990215-fbe4-470a-b112-05d59342573c';
  final start = LogicalCalendar.dayStart('2024-02-29');
  final next = LogicalCalendar.dayEnd('2024-02-29');

  CriteriaVersion version(int number, int effectiveAt, {String owner = id}) =>
      CriteriaVersion(
        constantId: owner,
        versionNo: number,
        measurement: number == 1
            ? Measurement.count(NumericComparison.atLeast, 10, unit: 'pages')
            : Measurement.duration(NumericComparison.exactly, 1500),
        recurrence: number == 1
            ? const Recurrence.daily()
            : Recurrence.weeklyQuota(3),
        effectiveAt: effectiveAt,
        createdAt: start,
        updatedAt: start,
      );

  DailyConstant constant(
    List<CriteriaVersion> history, {
    String name = 'قراءة',
    int last = 4,
  }) => DailyConstant(
    id: id,
    name: name,
    description: 'daily practice',
    colorKey: 'green',
    iconKey: 'book',
    activationAt: start,
    createdAt: start,
    updatedAt: next,
    lastVersionNo: last,
    criteriaVersions: history,
  );

  group('D01–D03, S03, V01–V03, L01–L03 / AC03 (model integrity only)', () {
    test(
      'immutable original criteria, gaps and independent lifecycle history',
      () {
        final original = version(1, start);
        final later = version(3, next);
        final input = [original, later];
        final definition = constant(input);
        input.clear();
        expect(definition.criteriaVersions, [original, later]);
        expect(
          () => definition.criteriaVersions.clear(),
          throwsUnsupportedError,
        );
        expect(definition.id, id);
        expect(definition.activationAt, start);
        expect(definition.lastVersionNo, 4);
        expect(original.measurement.targetValue, 10);
        expect(original.measurement.unit, 'pages');
        expect(original.recurrence.type, RecurrenceType.daily);
        expect(later.measurement.type, MeasurementType.duration);
        expect(later.recurrence.weeklyQuota, 3);
        expect(LifecycleState.values.map((e) => e.name), [
          'active',
          'paused',
          'archived',
        ]);
        final pause = LifecycleTransition(
          constantId: id,
          transitionNo: 1,
          targetState: LifecycleState.paused,
          occurredAt: start + 1,
        );
        final resume = LifecycleTransition(
          constantId: id,
          transitionNo: 2,
          targetState: LifecycleState.active,
          occurredAt: start + 1,
        );
        expect(pause.occurredAt, resume.occurredAt);
        expect(pause.transitionNo, lessThan(resume.transitionNo));
        expect(pause.targetState, LifecycleState.paused);
        expect(definition.criteriaVersions.first, same(original));
      },
    );

    test(
      'requires a first version, one owner, increasing unique keys and times',
      () {
        final initial = version(1, start);
        expect(() => constant([]), throwsArgumentError);
        expect(() => constant([version(2, start)]), throwsArgumentError);
        expect(
          () => constant([initial, version(2, next, owner: otherId)]),
          throwsArgumentError,
        );
        expect(
          () => constant([initial, version(1, next)]),
          throwsArgumentError,
        );
        expect(
          () => constant([initial, version(2, start)]),
          throwsArgumentError,
        );
        expect(
          () => constant([initial, version(2, next)], last: 1),
          throwsArgumentError,
        );
        expect(() => constant([initial], name: '  '), throwsArgumentError);
      },
    );

    test('invalid UUIDs, nonpositive numbers and future excuses fail', () {
      expect(() => version(0, start), throwsRangeError);
      expect(() => version(1, start, owner: 'not-a-uuid'), throwsArgumentError);
      expect(
        () => LifecycleTransition(
          constantId: id,
          transitionNo: 0,
          targetState: LifecycleState.archived,
          occurredAt: start,
        ),
        throwsRangeError,
      );
      expect(
        () => DailyExcuse(
          constantId: id,
          logicalDate: '2024-03-01',
          recordedAt: start,
          updatedAt: start,
        ),
        throwsArgumentError,
      );
      expect(
        () => DailyExcuse(
          constantId: '',
          logicalDate: '2024-02-29',
          recordedAt: start,
          updatedAt: start,
        ),
        throwsArgumentError,
      );
    });
  });
}
