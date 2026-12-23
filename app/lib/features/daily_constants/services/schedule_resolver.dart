import 'package:app/core/time/logical_calendar.dart';
import 'package:app/core/time/mod_recurrence.dart';
import 'package:app/core/time/time_guard.dart';

import '../models/mod_constant_change.dart';
import '../models/mod_criteria_version.dart';
import '../models/mod_daily_constant.dart';
import '../models/mod_lifecycle_transition.dart';

enum Exclusion {
  beforeActivation,
  notScheduled,
  paused,
  archived,
  noTimeOpportunity,
}

final class ScheduledDay {
  ScheduledDay._(
    this.constantId,
    this.date,
    this.periodStart,
    this.criteria,
    this.initialState,
    this.referenceState,
    this.isClosed,
    this.isProjection,
    Set<Exclusion> reasons,
  ) : reasons = Set.unmodifiable(reasons);

  final String constantId;
  final String date;
  int get dayStart => LogicalCalendar.dayStart(date);
  int get dayEnd => LogicalCalendar.dayEnd(date);

  // Absent together only on dates wholly before activation.
  final int? periodStart;
  final CriteriaVersion? criteria;
  final LifecycleState? initialState;
  // No current management state is asserted during clock rollback.
  final LifecycleState? referenceState;
  final bool isClosed;
  final bool isProjection;
  final Set<Exclusion> reasons;
  bool get structurallyEligible => reasons.isEmpty;
  bool get belongsToQuota =>
      criteria?.recurrence.type == RecurrenceType.weeklyQuota;
}

final class ScheduledWeek {
  ScheduledWeek._(this.days, this.isClosed, this.isFuture);
  final List<ScheduledDay> days;
  final bool isClosed;
  final bool isFuture;
  String get saturday => days.first.date;
  String get constantId => days.first.constantId;
  Iterable<ScheduledDay> get quotaDays =>
      days.where((day) => day.belongsToQuota);
  // V02 validation guarantees at most one weekly version per week.
  CriteriaVersion? get quotaVersion => quotaDays.firstOrNull?.criteria;
}

final class ScheduleResolver {
  ScheduleResolver(
    this.constant,
    Iterable<LifecycleTransition> transitions,
    this.time,
  ) : _events = transitions.toList()
        ..sort((a, b) {
          final order = a.occurredAt.compareTo(b.occurredAt);
          return order != 0 ? order : a.transitionNo.compareTo(b.transitionNo);
        }) {
    final seen = <int>{};
    if (_events.any(
      (e) => e.constantId != constant.id || !seen.add(e.transitionNo),
    )) {
      throw ChangeFailure.inconsistentHistory;
    }
    final history = constant.criteriaVersions;
    if (history.first.effectiveAt != constant.activationAt) {
      throw ChangeFailure.inconsistentHistory;
    }
    for (var i = 1; i < history.length; i++) {
      final old = history[i - 1];
      final next = history[i];
      if (next.createdAt < old.effectiveAt ||
          next.effectiveAt !=
              LogicalCalendar.nextSafeBoundary(
                next.createdAt,
                old.recurrence.type,
              )) {
        throw ChangeFailure.inconsistentHistory;
      }
    }
  }

  final DailyConstant constant;
  final List<LifecycleTransition> _events;
  final TimeGuard time;

  CriteriaVersion? resolveCriteria(int instant) {
    LogicalCalendar.checkInstant(instant);
    return constant.effectiveAt(instant);
  }

  LifecycleState resolveLifecycle(int instant) {
    LogicalCalendar.checkInstant(instant);
    for (final event in _events.reversed) {
      if (event.occurredAt <= instant) return event.targetState;
    }
    return LifecycleState.active;
  }

  ScheduledDay resolveDay(String date) {
    final start = LogicalCalendar.dayStart(date);
    final end = LogicalCalendar.dayEnd(date);
    final closed = end <= time.checkpoint.acceptedThrough;
    final now = time.trustedNow;
    if (!closed && now == null) throw ChangeFailure.untrustedTime;
    final activation = constant.activationAt;
    final period = activation >= end
        ? null
        : (activation > start ? activation : start);
    final version = period == null ? null : resolveCriteria(period);
    final state = period == null ? null : resolveLifecycle(period);
    final reasons = <Exclusion>{};
    if (period == null) {
      reasons.add(Exclusion.beforeActivation);
    } else {
      if (version == null) throw ChangeFailure.inconsistentHistory;
      final mask = version.recurrence.weekdaysMask;
      if (mask != null &&
          mask & Recurrence.weekdayBit(LogicalCalendar.weekday(date)) == 0) {
        reasons.add(Exclusion.notScheduled);
      }
      if (state == LifecycleState.paused) reasons.add(Exclusion.paused);
      if (state == LifecycleState.archived) reasons.add(Exclusion.archived);
      if (version.measurement.timeTarget?.hasOpportunityFrom(period) == false) {
        reasons.add(Exclusion.noTimeOpportunity);
      }
    }
    return ScheduledDay._(
      constant.id,
      date,
      period,
      version,
      state,
      now == null ? null : resolveLifecycle(now),
      closed,
      now != null && (period ?? start) > now,
      reasons,
    );
  }

  ScheduledWeek resolveWeek(String date) {
    final first = LogicalCalendar.logicalDate(LogicalCalendar.weekStart(date));
    return ScheduledWeek._(
      List.unmodifiable([
        for (var i = 0; i < 7; i++)
          resolveDay(LogicalCalendar.addDays(first, i)),
      ]),
      LogicalCalendar.isWeekClosed(date, time.checkpoint.acceptedThrough),
      time.trustedNow != null &&
          LogicalCalendar.weekStart(date) > time.trustedNow!,
    );
  }

  List<ScheduledDay> previewSchedule(String firstDate, int days) {
    final now = time.trustedNow;
    if (now == null) throw ChangeFailure.untrustedTime;
    if (days < 1 || LogicalCalendar.dayStart(firstDate) <= now) {
      throw ArgumentError('Expected a nonempty range starting after today.');
    }
    LogicalCalendar.addDays(firstDate, days - 1);
    return List.unmodifiable([
      for (var i = 0; i < days; i++)
        resolveDay(LogicalCalendar.addDays(firstDate, i)),
    ]);
  }
}

final class ScheduleSnapshot {
  ScheduleSnapshot(this.time, Map<String, ScheduleResolver> schedules)
    : schedules = Map.unmodifiable(schedules);
  final TimeGuard time;
  final Map<String, ScheduleResolver> schedules;

  List<ScheduledDay>? get today {
    final date = time.logicalDate;
    return date == null
        ? null
        : [for (final resolver in schedules.values) resolver.resolveDay(date)];
  }
}
