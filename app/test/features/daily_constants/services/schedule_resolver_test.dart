import 'package:app/core/time/logical_calendar.dart';
import 'package:app/core/time/mod_recurrence.dart';
import 'package:app/core/time/mod_time_checkpoint.dart';
import 'package:app/core/time/time_guard.dart';
import 'package:app/features/daily_constants/models/mod_constant_change.dart';
import 'package:app/features/daily_constants/models/mod_criteria_version.dart';
import 'package:app/features/daily_constants/models/mod_daily_constant.dart';
import 'package:app/features/daily_constants/models/mod_lifecycle_transition.dart';
import 'package:app/features/daily_constants/models/mod_measurement.dart';
import 'package:app/features/daily_constants/services/schedule_resolver.dart';
import 'package:test/test.dart';

const _id = '00000000-0000-4000-8000-000000000010';
const _otherId = '00000000-0000-4000-8000-000000000011';
const _sat = '2026-12-19';
const _sun = '2026-12-20';
const _mon = '2026-12-21';
const _tue = '2026-12-22';
const _wed = '2026-12-23';
const _thu = '2026-12-24';
const _fri = '2026-12-25';
const _nextSat = '2026-12-26';

final _satStart = LogicalCalendar.dayStart(_sat);
final _wedStart = LogicalCalendar.dayStart(_wed);
final _thuStart = LogicalCalendar.dayStart(_thu);
final _nextSatStart = LogicalCalendar.dayStart(_nextSat);
const _hour = Duration.millisecondsPerHour;
const _min = Duration.millisecondsPerMinute;

CriteriaVersion _version({
  String constantId = _id,
  int versionNo = 1,
  Measurement? measurement,
  Recurrence recurrence = const Recurrence.daily(),
  required int effectiveAt,
  int? createdAt,
  int? updatedAt,
}) => CriteriaVersion(
  constantId: constantId,
  versionNo: versionNo,
  measurement: measurement ?? const Measurement.boolean(),
  recurrence: recurrence,
  effectiveAt: effectiveAt,
  createdAt: createdAt ?? effectiveAt,
  updatedAt: updatedAt ?? effectiveAt,
);

DailyConstant _constant({
  String id = _id,
  required int activationAt,
  int? createdAt,
  int? lastVersionNo,
  List<CriteriaVersion>? versions,
  Measurement? measurement,
  Recurrence recurrence = const Recurrence.daily(),
}) {
  final list =
      versions ??
      [
        _version(
          constantId: id,
          versionNo: 1,
          measurement: measurement,
          recurrence: recurrence,
          effectiveAt: activationAt,
          createdAt: createdAt ?? activationAt,
        ),
      ];
  return DailyConstant(
    id: id,
    name: 'ثابت اختبار',
    activationAt: activationAt,
    lastVersionNo: lastVersionNo ?? list.last.versionNo,
    createdAt: createdAt ?? activationAt,
    updatedAt: list.last.updatedAt,
    criteriaVersions: list,
  );
}

LifecycleTransition _event(
  int no,
  LifecycleState state,
  int occurredAt, {
  String constantId = _id,
}) => LifecycleTransition(
  constantId: constantId,
  transitionNo: no,
  targetState: state,
  occurredAt: occurredAt,
);

TimeGuard _time(int observedAt, {int? acceptedThrough}) => TimeGuard.check(
  observedAt,
  previous: acceptedThrough == null ? null : TimeCheckpoint(acceptedThrough),
);

void main() {
  group('Activation (S02–S04 / AC02 partial)', () {
    test('day before activation is excluded with no period or criteria', () {
      final parent = _constant(activationAt: _wedStart, createdAt: _satStart);
      final resolver = ScheduleResolver(
        parent,
        const [],
        _time(_thuStart + _hour),
      );
      final before = resolver.resolveDay(_tue);
      expect(before.structurallyEligible, isFalse);
      expect(before.reasons, {Exclusion.beforeActivation});
      expect(before.periodStart, isNull);
      expect(before.criteria, isNull);
      expect(before.initialState, isNull);
      expect(before.isClosed, isTrue);
      expect(before.isProjection, isFalse);

      final onDay = resolver.resolveDay(_wed);
      expect(onDay.structurallyEligible, isTrue);
      expect(onDay.reasons, isEmpty);
      expect(onDay.periodStart, _wedStart);
      expect(onDay.dayEnd, _thuStart);
      expect(onDay.criteria?.versionNo, 1);
      expect(onDay.initialState, LifecycleState.active);
    });

    test('mid-day activation preserves full dayEnd and full first target', () {
      final activation = _wedStart + 9 * _hour;
      final parent = _constant(
        activationAt: activation,
        createdAt: _wedStart,
        measurement: Measurement.count(
          NumericComparison.atLeast,
          10,
          unit: 'صفحة',
        ),
      );
      final beforeNow = ScheduleResolver(
        parent,
        const [],
        _time(activation - 1),
      ).resolveDay(_wed);
      expect(beforeNow.periodStart, activation);
      expect(beforeNow.dayEnd, _thuStart);
      expect(beforeNow.criteria?.measurement.targetValue, 10);
      expect(beforeNow.isProjection, isTrue);
      expect(beforeNow.structurallyEligible, isTrue);

      final afterNow = ScheduleResolver(
        parent,
        const [],
        _time(activation),
      ).resolveDay(_wed);
      expect(afterNow.isProjection, isFalse);
      expect(afterNow.structurallyEligible, isTrue);
    });

    test('activation at exact dayEnd excludes the previous day', () {
      final parent = _constant(activationAt: _thuStart, createdAt: _satStart);
      final resolver = ScheduleResolver(parent, const [], _time(_thuStart));
      expect(resolver.resolveDay(_wed).reasons, {Exclusion.beforeActivation});
      expect(resolver.resolveDay(_thu).structurallyEligible, isTrue);
    });

    test('paused or archived at activation instant excludes first day', () {
      final activation = _wedStart + 8 * _hour;
      final parent = _constant(activationAt: activation, createdAt: _satStart);
      for (final state in [LifecycleState.paused, LifecycleState.archived]) {
        final resolver = ScheduleResolver(parent, [
          _event(1, state, activation),
        ], _time(_thuStart));
        final day = resolver.resolveDay(_wed);
        expect(day.structurallyEligible, isFalse);
        expect(day.initialState, state);
        expect(day.reasons, {
          state == LifecycleState.paused
              ? Exclusion.paused
              : Exclusion.archived,
        });
      }
      // Transition strictly before activation also governs the first period.
      final priorPause = ScheduleResolver(parent, [
        _event(1, LifecycleState.paused, activation - 1),
      ], _time(_thuStart)).resolveDay(_wed);
      expect(priorPause.reasons, {Exclusion.paused});
    });

    test('future activation is marked as projection', () {
      final parent = _constant(
        activationAt: _nextSatStart,
        createdAt: _satStart,
      );
      final resolver = ScheduleResolver(
        parent,
        const [],
        _time(_satStart + _hour),
      );
      expect(resolver.resolveDay(_fri).reasons, {Exclusion.beforeActivation});
      final first = resolver.resolveDay(_nextSat);
      expect(first.structurallyEligible, isTrue);
      expect(first.isProjection, isTrue);
      expect(first.isClosed, isFalse);
    });
  });

  group('Recurrence (S01 / S05)', () {
    test('specificDays covers all 127 valid masks without duplication', () {
      final dates = [_sat, _sun, _mon, _tue, _wed, _thu, _fri];
      for (var mask = 1; mask <= 127; mask++) {
        final parent = _constant(
          activationAt: _satStart,
          recurrence: Recurrence.specificDays(mask),
        );
        final resolver = ScheduleResolver(
          parent,
          const [],
          _time(_nextSatStart),
        );
        final seen = <String>{};
        for (var bit = 0; bit < 7; bit++) {
          final day = resolver.resolveDay(dates[bit]);
          expect(seen.add(day.date), isTrue);
          final expected = (mask & (1 << bit)) != 0;
          expect(day.structurallyEligible, expected);
          if (!expected) {
            expect(day.reasons, {Exclusion.notScheduled});
          }
        }
      }
    });

    test('specificDays mask change does not alter history', () {
      final satOnly = Recurrence.specificDays(
        Recurrence.weekdayBit(DateTime.saturday),
      );
      final sunOnly = Recurrence.specificDays(
        Recurrence.weekdayBit(DateTime.sunday),
      );
      final parent = _constant(
        activationAt: _satStart,
        versions: [
          _version(versionNo: 1, recurrence: satOnly, effectiveAt: _satStart),
          _version(
            versionNo: 2,
            recurrence: sunOnly,
            effectiveAt: LogicalCalendar.dayStart(_mon),
            createdAt: LogicalCalendar.dayStart(_sun) + 10 * _hour,
          ),
        ],
      );
      // Effective boundary on Monday (unscheduled in both versions!) still activates v2.
      final resolver = ScheduleResolver(parent, const [], _time(_nextSatStart));
      expect(resolver.resolveDay(_sat).structurallyEligible, isTrue);
      expect(resolver.resolveDay(_sat).criteria?.versionNo, 1);
      expect(resolver.resolveDay(_sun).reasons, {Exclusion.notScheduled});
      expect(resolver.resolveDay(_sun).criteria?.versionNo, 1);
      expect(resolver.resolveDay(_mon).reasons, {Exclusion.notScheduled});
      expect(resolver.resolveDay(_mon).criteria?.versionNo, 2);
      expect(resolver.resolveDay(_sun).date, _sun);
      final nextSun = resolver.resolveDay(LogicalCalendar.addDays(_sun, 7));
      expect(nextSun.structurallyEligible, isTrue);
      expect(nextSun.criteria?.versionNo, 2);
    });
  });

  group('Criteria History & Integrity (V01–V04)', () {
    test('resolveCriteria respects half-open intervals and version gaps', () {
      final change1Created = _satStart + 5 * _hour;
      final change1Effective = LogicalCalendar.dayStart(_sun);
      final change3Created = _wedStart + 3 * _hour;
      final change3Effective = _thuStart;
      final parent = _constant(
        activationAt: _satStart,
        lastVersionNo: 4,
        versions: [
          _version(versionNo: 1, effectiveAt: _satStart),
          _version(
            versionNo: 2,
            effectiveAt: change1Effective,
            createdAt: change1Created,
          ),
          // Version 3 was cancelled (gap), version 4 issued later.
          _version(
            versionNo: 4,
            effectiveAt: change3Effective,
            createdAt: change3Created,
          ),
        ],
      );
      final resolver = ScheduleResolver(parent, const [], _time(_nextSatStart));
      expect(resolver.resolveCriteria(_satStart - 1), isNull);
      expect(resolver.resolveCriteria(_satStart)?.versionNo, 1);
      expect(resolver.resolveCriteria(change1Effective - 1)?.versionNo, 1);
      expect(resolver.resolveCriteria(change1Effective)?.versionNo, 2);
      expect(resolver.resolveCriteria(change3Effective - 1)?.versionNo, 2);
      expect(resolver.resolveCriteria(change3Effective)?.versionNo, 4);
      expect(resolver.resolveCriteria(_nextSatStart)?.versionNo, 4);
    });

    test('rejects inconsistent criteria and transition histories', () {
      final wrongActivation = _constant(
        activationAt: _satStart,
        versions: [_version(versionNo: 1, effectiveAt: _satStart + 1)],
      );
      expect(
        () => ScheduleResolver(wrongActivation, const [], _time(_satStart)),
        throwsA(ChangeFailure.inconsistentHistory),
      );

      final wrongBoundary = _constant(
        activationAt: _satStart,
        versions: [
          _version(versionNo: 1, effectiveAt: _satStart),
          _version(
            versionNo: 2,
            effectiveAt: _wedStart,
            createdAt: _satStart + _hour,
          ),
        ],
      );
      expect(
        () => ScheduleResolver(wrongBoundary, const [], _time(_nextSatStart)),
        throwsA(ChangeFailure.inconsistentHistory),
      );

      final parent = _constant(activationAt: _satStart);
      expect(
        () => ScheduleResolver(parent, [
          _event(1, LifecycleState.paused, _satStart, constantId: _otherId),
        ], _time(_satStart)),
        throwsA(ChangeFailure.inconsistentHistory),
      );
      expect(
        () => ScheduleResolver(parent, [
          _event(1, LifecycleState.paused, _satStart),
          _event(1, LifecycleState.active, _satStart + 1),
        ], _time(_satStart)),
        throwsA(ChangeFailure.inconsistentHistory),
      );
    });

    test('all nine recurrence transitions obey V02 safe boundaries', () {
      final types = <Recurrence>[
        const Recurrence.daily(),
        Recurrence.specificDays(127),
        Recurrence.weeklyQuota(3),
      ];
      for (final from in types) {
        for (final to in types) {
          final created = _monStart() + 12 * _hour;
          final effective = LogicalCalendar.nextSafeBoundary(
            created,
            from.type,
          );
          final parent = _constant(
            activationAt: _satStart,
            versions: [
              _version(versionNo: 1, recurrence: from, effectiveAt: _satStart),
              _version(
                versionNo: 2,
                recurrence: to,
                effectiveAt: effective,
                createdAt: created,
              ),
            ],
          );
          final resolver = ScheduleResolver(
            parent,
            const [],
            _time(_nextSatStart + 24 * _hour),
          );
          expect(resolver.resolveCriteria(effective - 1)?.versionNo, 1);
          expect(resolver.resolveCriteria(effective)?.versionNo, 2);
        }
      }
    });
  });

  group('Lifecycle & Current-Day Protection (L01–L04 / AC09 partial)', () {
    test('covers all six mandatory intra-day transition scenarios', () {
      final cases =
          <
            ({
              String label,
              List<LifecycleTransition> events,
              bool eligible,
              LifecycleState initial,
              LifecycleState current,
            })
          >[
            (
              label: 'Active -> Paused',
              events: [
                _event(1, LifecycleState.paused, _wedStart + 14 * _hour),
              ],
              eligible: true,
              initial: LifecycleState.active,
              current: LifecycleState.paused,
            ),
            (
              label: 'Active -> Archived',
              events: [
                _event(1, LifecycleState.archived, _wedStart + 14 * _hour),
              ],
              eligible: true,
              initial: LifecycleState.active,
              current: LifecycleState.archived,
            ),
            (
              label: 'Paused -> Active',
              events: [
                _event(1, LifecycleState.paused, _satStart),
                _event(2, LifecycleState.active, _wedStart + 14 * _hour),
              ],
              eligible: false,
              initial: LifecycleState.paused,
              current: LifecycleState.active,
            ),
            (
              label: 'Archived -> Active',
              events: [
                _event(1, LifecycleState.archived, _satStart),
                _event(2, LifecycleState.active, _wedStart + 14 * _hour),
              ],
              eligible: false,
              initial: LifecycleState.archived,
              current: LifecycleState.active,
            ),
            (
              label: 'Active -> Paused -> Active',
              events: [
                _event(1, LifecycleState.paused, _wedStart + 10 * _hour),
                _event(2, LifecycleState.active, _wedStart + 14 * _hour),
              ],
              eligible: true,
              initial: LifecycleState.active,
              current: LifecycleState.active,
            ),
            (
              label: 'Paused -> Active -> Paused',
              events: [
                _event(1, LifecycleState.paused, _satStart),
                _event(2, LifecycleState.active, _wedStart + 10 * _hour),
                _event(3, LifecycleState.paused, _wedStart + 14 * _hour),
              ],
              eligible: false,
              initial: LifecycleState.paused,
              current: LifecycleState.paused,
            ),
          ];

      final parent = _constant(activationAt: _satStart);
      final ref = _wedStart + 18 * _hour;
      for (final c in cases) {
        final day = ScheduleResolver(
          parent,
          c.events,
          _time(ref),
        ).resolveDay(_wed);
        expect(day.structurallyEligible, c.eligible, reason: c.label);
        expect(day.initialState, c.initial, reason: c.label);
        expect(day.referenceState, c.current, reason: c.label);
      }
    });

    test('boundary transitions at -1ms, 0ms and +1ms from dayStart', () {
      final parent = _constant(activationAt: _satStart);
      // Pause at dayStart - 1ms -> day starts paused.
      expect(
        ScheduleResolver(parent, [
          _event(1, LifecycleState.paused, _wedStart - 1),
        ], _time(_thuStart)).resolveDay(_wed).reasons,
        {Exclusion.paused},
      );
      // Pause at exact dayStart -> day starts paused.
      expect(
        ScheduleResolver(parent, [
          _event(1, LifecycleState.paused, _wedStart),
        ], _time(_thuStart)).resolveDay(_wed).reasons,
        {Exclusion.paused},
      );
      // Pause at dayStart + 1ms -> today protected, tomorrow excluded.
      final plusOne = ScheduleResolver(parent, [
        _event(1, LifecycleState.paused, _wedStart + 1),
      ], _time(_thuStart + _hour));
      expect(plusOne.resolveDay(_wed).structurallyEligible, isTrue);
      expect(plusOne.resolveDay(_thu).reasons, {Exclusion.paused});
    });

    test('equal timestamps resolve deterministically by transitionNo', () {
      final parent = _constant(activationAt: _satStart);
      // Supply out of order to verify sorting.
      final events = [
        _event(3, LifecycleState.archived, _wedStart),
        _event(1, LifecycleState.paused, _wedStart),
        _event(2, LifecycleState.active, _wedStart),
      ];
      final resolver = ScheduleResolver(parent, events, _time(_thuStart));
      expect(resolver.resolveLifecycle(_wedStart), LifecycleState.archived);
      expect(resolver.resolveDay(_wed).reasons, {Exclusion.archived});
    });
  });

  group('Time Opportunity (M05–M06 / AC06 partial)', () {
    test('Before, At and After opportunity and missed deadline rule', () {
      // Before 08:00 (minute 480).
      final beforeTarget = Measurement.time(TimeComparison.before, 8 * 60);
      final targetAt8 = _wedStart + 8 * _hour;
      expect(
        ScheduleResolver(
          _constant(activationAt: targetAt8 - 1, measurement: beforeTarget),
          const [],
          _time(_thuStart),
        ).resolveDay(_wed).structurallyEligible,
        isTrue,
      );
      expect(
        ScheduleResolver(
          _constant(activationAt: targetAt8, measurement: beforeTarget),
          const [],
          _time(_thuStart),
        ).resolveDay(_wed).reasons,
        {Exclusion.noTimeOpportunity},
      );
      // Missed deadline at 12:00 does NOT drop eligibility of a day active from 00:00.
      final missedDeadline = ScheduleResolver(
        _constant(activationAt: _wedStart, measurement: beforeTarget),
        const [],
        _time(_wedStart + 12 * _hour),
      ).resolveDay(_wed);
      expect(missedDeadline.structurallyEligible, isTrue);
      expect(missedDeadline.isClosed, isFalse);

      // At 08:00: [08:00, 08:01).
      final atTarget = Measurement.time(TimeComparison.at, 8 * 60);
      expect(
        ScheduleResolver(
          _constant(activationAt: targetAt8 + _min - 1, measurement: atTarget),
          const [],
          _time(_thuStart),
        ).resolveDay(_wed).structurallyEligible,
        isTrue,
      );
      expect(
        ScheduleResolver(
          _constant(activationAt: targetAt8 + _min, measurement: atTarget),
          const [],
          _time(_thuStart),
        ).resolveDay(_wed).reasons,
        {Exclusion.noTimeOpportunity},
      );

      // After 23:58 (latest valid minute): always includes dayEnd - 1.
      final afterTarget = Measurement.time(TimeComparison.after, 23 * 60 + 58);
      expect(
        ScheduleResolver(
          _constant(activationAt: _thuStart - 1, measurement: afterTarget),
          const [],
          _time(_thuStart),
        ).resolveDay(_wed).structurallyEligible,
        isTrue,
      );
    });
  });

  group('WeeklyQuota Identity (Q01–Q02)', () {
    test('mid-week activation keeps Saturday identity and original quota', () {
      for (var i = 0; i < 7; i++) {
        final date = LogicalCalendar.addDays(_sat, i);
        final parent = _constant(
          activationAt: LogicalCalendar.dayStart(date),
          recurrence: Recurrence.weeklyQuota(5),
        );
        final resolver = ScheduleResolver(
          parent,
          const [],
          _time(_nextSatStart),
        );
        final week = resolver.resolveWeek(_fri);
        expect(week.saturday, _sat);
        expect(week.constantId, _id);
        expect(week.days, hasLength(7));
        expect(week.quotaVersion?.recurrence.weeklyQuota, 5);
        expect(week.quotaDays, hasLength(7 - i));
        expect(
          week.days.where((d) => d.structurallyEligible),
          hasLength(7 - i),
        );
        expect(week.isClosed, isTrue);
      }
    });

    test('Daily to WeeklyQuota mid-week keeps non-overlapping days', () {
      final parent = _constant(
        activationAt: _satStart,
        versions: [
          _version(versionNo: 1, effectiveAt: _satStart),
          _version(
            versionNo: 2,
            recurrence: Recurrence.weeklyQuota(2),
            effectiveAt: _thuStart,
            createdAt: _wedStart + 10 * _hour,
          ),
        ],
      );
      final week = ScheduleResolver(
        parent,
        const [],
        _time(_nextSatStart),
      ).resolveWeek(_wed);
      expect(week.days.where((d) => !d.belongsToQuota), hasLength(5));
      expect(week.quotaDays.map((d) => d.date), [_thu, _fri]);
      expect(week.quotaVersion?.versionNo, 2);
      expect(week.quotaVersion?.recurrence.weeklyQuota, 2);
    });

    test('WeeklyQuota to Daily transitions cleanly at next Saturday', () {
      final parent = _constant(
        activationAt: _satStart,
        versions: [
          _version(
            versionNo: 1,
            recurrence: Recurrence.weeklyQuota(4),
            effectiveAt: _satStart,
          ),
          _version(
            versionNo: 2,
            recurrence: const Recurrence.daily(),
            effectiveAt: _nextSatStart,
            createdAt: _wedStart + 10 * _hour,
          ),
        ],
      );
      final resolver = ScheduleResolver(
        parent,
        const [],
        _time(_nextSatStart + 24 * _hour),
      );
      final firstWeek = resolver.resolveWeek(_sat);
      expect(firstWeek.quotaDays, hasLength(7));
      expect(firstWeek.quotaVersion?.versionNo, 1);

      final secondWeek = resolver.resolveWeek(_nextSat);
      expect(secondWeek.quotaDays, isEmpty);
      expect(secondWeek.quotaVersion, isNull);
      expect(secondWeek.days.first.criteria?.versionNo, 2);
      expect(secondWeek.isClosed, isFalse);
    });

    test('week with zero eligible quota days stays valid without failure', () {
      final parent = _constant(
        activationAt: _satStart,
        recurrence: Recurrence.weeklyQuota(3),
      );
      final week = ScheduleResolver(parent, [
        _event(1, LifecycleState.paused, _satStart),
      ], _time(_nextSatStart)).resolveWeek(_mon);
      expect(week.quotaDays, hasLength(7));
      expect(week.days.where((d) => d.structurallyEligible), isEmpty);
      expect(week.quotaVersion?.recurrence.weeklyQuota, 3);
    });

    test('multiple exclusions combine without duplicating the day', () {
      final parent = _constant(
        activationAt: _wedStart + 9 * _hour,
        measurement: Measurement.time(TimeComparison.before, 8 * 60),
        recurrence: Recurrence.specificDays(
          Recurrence.weekdayBit(DateTime.saturday),
        ),
      );
      final day = ScheduleResolver(parent, [
        _event(1, LifecycleState.paused, _satStart),
      ], _time(_thuStart)).resolveDay(_wed);
      expect(day.reasons, {
        Exclusion.notScheduled,
        Exclusion.paused,
        Exclusion.noTimeOpportunity,
      });
      expect(day.structurallyEligible, isFalse);
    });
  });

  group('Closure, Rollback & Preview (T05 / T06 / AC13 partial)', () {
    test('closed history remains readable during clock rollback', () {
      final parent = _constant(activationAt: _satStart);
      final rollback = _time(_satStart + 1000, acceptedThrough: _wedStart);
      expect(rollback.hasContradiction, isTrue);
      expect(rollback.trustedNow, isNull);
      expect(rollback.logicalDate, isNull);

      final resolver = ScheduleResolver(parent, const [], rollback);
      final closed = resolver.resolveDay(_tue);
      expect(closed.isClosed, isTrue);
      expect(closed.structurallyEligible, isTrue);
      expect(closed.referenceState, isNull);

      expect(
        () => resolver.resolveDay(_wed),
        throwsA(ChangeFailure.untrustedTime),
      );
      expect(
        () => resolver.previewSchedule(_thu, 3),
        throwsA(ChangeFailure.untrustedTime),
      );
    });

    test('previewSchedule projects future range without mutating time', () {
      final now = _wedStart + 12 * _hour;
      final guard = _time(now);
      final parent = _constant(
        activationAt: _satStart,
        versions: [
          _version(versionNo: 1, effectiveAt: _satStart),
          _version(
            versionNo: 2,
            recurrence: Recurrence.weeklyQuota(3),
            effectiveAt: _nextSatStart,
            createdAt: LogicalCalendar.dayStart(_fri) + _hour,
          ),
        ],
      );
      final resolver = ScheduleResolver(parent, [
        _event(1, LifecycleState.paused, _wedStart + 6 * _hour),
      ], guard);
      final preview = resolver.previewSchedule(_thu, 10);
      expect(preview, hasLength(10));
      expect(preview.every((d) => d.isProjection && !d.isClosed), isTrue);
      expect(preview.first.date, _thu);
      expect(preview.first.reasons, {Exclusion.paused});
      expect(preview[2].date, _nextSat);
      expect(preview[2].criteria?.versionNo, 2);
      // Guard stayed strictly unchanged.
      expect(guard.checkpoint.acceptedThrough, _wedStart);
      expect(guard.observedAt, now);

      expect(() => resolver.previewSchedule(_wed, 1), throwsArgumentError);
      expect(() => resolver.previewSchedule(_thu, 0), throwsArgumentError);
    });
  });
}

int _monStart() => LogicalCalendar.dayStart(_mon);
