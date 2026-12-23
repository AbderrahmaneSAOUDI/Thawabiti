import 'dart:convert';

import 'package:app/core/time/logical_calendar.dart';
import 'package:app/core/time/mod_recurrence.dart';

import 'domain_validation.dart';
import 'mod_criteria_version.dart';
import 'mod_daily_constant.dart';
import 'mod_measurement.dart';

enum ChangeFailure implements Exception {
  invalidInput,
  missingConstant,
  untrustedTime,
  alreadyActive,
  notActive,
  pendingExists,
  wrongVersion,
  unchanged,
  confirmationRequired,
  stalePreview,
  inconsistentHistory,
}

extension CriteriaHistory on DailyConstant {
  CriteriaVersion? effectiveAt(int instant) {
    if (instant < activationAt) return null;
    return criteriaVersions.where((v) => v.effectiveAt <= instant).lastOrNull;
  }

  CriteriaVersion? initialBefore(int instant) =>
      instant < activationAt ? criteriaVersions.first : null;
  CriteriaVersion? futureAt(int instant) =>
      instant >= activationAt && criteriaVersions.last.effectiveAt > instant
      ? criteriaVersions.last
      : null;
}

final class Criteria {
  const Criteria(this.measurement, this.recurrence);
  Criteria.from(CriteriaVersion v) : this(v.measurement, v.recurrence);
  final Measurement measurement;
  final Recurrence recurrence;
  bool get weekly => recurrence.type == RecurrenceType.weeklyQuota;
  List<Object?> get values => [
    measurement.type.name,
    measurement.targetValue,
    measurement.unit,
    measurement.comparison?.name,
    measurement.timeTarget?.comparison.name,
    measurement.timeTarget?.minute,
    recurrence.type.name,
    recurrence.weekdaysMask,
    recurrence.weeklyQuota,
  ];
  bool sameAs(Criteria other) => jsonEncode(values) == jsonEncode(other.values);
}

enum StartMode { tomorrow, today, date }

final class Start {
  const Start.tomorrow() : mode = StartMode.tomorrow, date = null;
  const Start.today() : mode = StartMode.today, date = null;
  const Start.on(String this.date) : mode = StartMode.date;
  final StartMode mode;
  final String? date;

  int resolve(int now) {
    final today = LogicalCalendar.logicalDate(now);
    final at = switch (mode) {
      StartMode.today => now,
      StartMode.tomorrow => LogicalCalendar.dayEnd(today),
      StartMode.date => LogicalCalendar.dayStart(date!),
    };
    LogicalCalendar.checkInstant(at);
    if (mode == StartMode.date && at <= now) throw ChangeFailure.invalidInput;
    return at;
  }
}

/// Null patch means unchanged. Field(null) explicitly clears a value.
final class Field {
  const Field(this.value);
  final String? value;
}

sealed class ConstantChange {
  const ConstantChange(this.operationId, this.id);
  final String operationId;
  final String? id;
  String get action;
  List<Object?> get parameters;
  String get identity => jsonEncode([action, id, ...parameters]);
}

final class CreateConstant extends ConstantChange {
  const CreateConstant(
    String operationId,
    this.name,
    this.criteria, {
    this.description,
    this.colorKey,
    this.iconKey,
    this.start = const Start.tomorrow(),
  }) : super(operationId, null);
  final String name;
  final String? description, colorKey, iconKey;
  final Criteria criteria;
  final Start start;
  @override
  String get action => 'create';
  @override
  List<Object?> get parameters => [
    name,
    description,
    colorKey,
    iconKey,
    criteria.values,
    start.mode.name,
    start.date,
  ];
}

final class UpdateDetails extends ConstantChange {
  const UpdateDetails(
    super.operationId,
    String super.id, {
    this.name,
    this.description,
    this.colorKey,
    this.iconKey,
  });
  final String? name;
  final Field? description, colorKey, iconKey;
  @override
  String get action => 'details';
  @override
  List<Object?> get parameters => [
    name,
    for (final patch in [description, colorKey, iconKey])
      patch == null ? null : [patch.value],
  ];
}

final class UpdateInitial extends ConstantChange {
  const UpdateInitial(
    super.operationId,
    String super.id, {
    this.start,
    this.criteria,
  });
  final Start? start;
  final Criteria? criteria;
  @override
  String get action => 'initial';
  @override
  List<Object?> get parameters => [
    start?.mode.name,
    start?.date,
    criteria?.values,
  ];
}

final class ScheduleCriteria extends ConstantChange {
  const ScheduleCriteria(super.operationId, String super.id, this.criteria);
  final Criteria criteria;
  @override
  String get action => 'schedule';
  @override
  List<Object?> get parameters => [criteria.values];
}

final class EditFuture extends ConstantChange {
  const EditFuture(
    super.operationId,
    String super.id,
    this.version,
    this.criteria,
  );
  final int version;
  final Criteria criteria;
  @override
  String get action => 'editFuture';
  @override
  List<Object?> get parameters => [version, criteria.values];
}

final class CancelCriteria extends ConstantChange {
  const CancelCriteria(super.operationId, String super.id, this.version);
  final int version;
  @override
  String get action => 'cancel';
  @override
  List<Object?> get parameters => [version];
}

typedef ChangeReceipt = ({
  String id,
  int? version,
  int savedAt,
  int? effectiveAt,
});

/// No generated IDs or persistence. Recomputed at save time.
final class ChangePreview {
  ChangePreview._(
    this.request,
    this.before,
    this.now,
    this.proposed,
    this.effectiveAt,
    this.version,
  );
  final ConstantChange request;
  final DailyConstant? before;
  final int now;
  final Criteria proposed;
  final int effectiveAt;
  final int? version;
  CriteriaVersion? get current =>
      before?.effectiveAt(now) ?? before?.initialBefore(now);
  CriteriaVersion? get pending => before?.futureAt(now);
  bool get deferred => request is ScheduleCriteria || request is EditFuture;
  bool get preservesHistory => true;
  bool get transfersProgress => false;
  bool get targetChanged =>
      current != null &&
      (current!.measurement.type != proposed.measurement.type ||
          current!.measurement.targetValue !=
              proposed.measurement.targetValue ||
          current!.measurement.timeTarget?.minute !=
              proposed.measurement.timeTarget?.minute);
  bool get unitChanged =>
      current?.measurement.unit != proposed.measurement.unit;
  bool get comparisonChanged =>
      current?.measurement.comparison != proposed.measurement.comparison ||
      current?.measurement.timeTarget?.comparison !=
          proposed.measurement.timeTarget?.comparison;
  bool get recurrenceChanged =>
      current != null &&
      (current!.recurrence.type != proposed.recurrence.type ||
          current!.recurrence.weekdaysMask !=
              proposed.recurrence.weekdaysMask ||
          current!.recurrence.weeklyQuota != proposed.recurrence.weeklyQuota);
  bool get newStreakSegment =>
      deferred && Criteria.from(current!).weekly != proposed.weekly;
  bool get excludesEarlierWeekDays =>
      proposed.weekly &&
      request is! UpdateDetails &&
      request is! CancelCriteria &&
      LogicalCalendar.dayStart(LogicalCalendar.logicalDate(effectiveAt)) !=
          LogicalCalendar.weekStart(LogicalCalendar.logicalDate(effectiveAt));
  bool get startsToday => switch (request) {
    CreateConstant(:final start) => start.mode == StartMode.today,
    UpdateInitial(:final start) => start?.mode == StartMode.today,
    _ => false,
  };
  bool get fullFirstTarget => true;
  int get firstActivityFrom => effectiveAt;
  int get firstDayEnd =>
      LogicalCalendar.dayEnd(LogicalCalendar.logicalDate(effectiveAt));
  bool get abstinenceForRemainder =>
      proposed.measurement.type == MeasurementType.abstinence;
  bool get lacksTimeOpportunity {
    final target = proposed.measurement.timeTarget;
    if (target == null) return false;
    final start = target.startOn(LogicalCalendar.logicalDate(effectiveAt));
    final end = start + Duration.millisecondsPerMinute;
    return switch (target.comparison) {
      TimeComparison.before => effectiveAt >= start,
      TimeComparison.at => effectiveAt >= end,
      TimeComparison.after => end >= firstDayEnd,
    };
  }

  // Cancellation takes effect at save, but targets a fixed future boundary.
  int get _confirmationBoundary =>
      request is CancelCriteria ? pending!.effectiveAt : effectiveAt;

  void checkConfirmation(ChangePreview? confirmed) {
    if (!startsToday && confirmed == null) return;
    if (confirmed == null) throw ChangeFailure.confirmationRequired;
    if (confirmed.request.operationId != request.operationId ||
        confirmed.request.identity != request.identity ||
        LogicalCalendar.logicalDate(confirmed.now) !=
            LogicalCalendar.logicalDate(now) ||
        !confirmed.proposed.sameAs(proposed) ||
        confirmed.version != version ||
        confirmed.before?.activationAt != before?.activationAt ||
        confirmed.before?.updatedAt != before?.updatedAt ||
        confirmed.current?.versionNo != current?.versionNo ||
        confirmed.pending?.versionNo != pending?.versionNo ||
        (pending != null &&
            !Criteria.from(pending!)
                .sameAs(Criteria.from(confirmed.pending!))) ||
        (current != null &&
            !Criteria.from(current!)
                .sameAs(Criteria.from(confirmed.current!))) ||
        (request is! CancelCriteria &&
            confirmed.lacksTimeOpportunity != lacksTimeOpportunity) ||
        (!startsToday &&
            confirmed._confirmationBoundary != _confirmationBoundary)) {
      throw ChangeFailure.stalePreview;
    }
  }

  static ChangePreview plan(
    ConstantChange request,
    DailyConstant? before,
    int now,
  ) {
    try {
      LogicalCalendar.checkInstant(now);
      if (request.operationId.trim().isEmpty) throw ChangeFailure.invalidInput;
      if (request is CreateConstant) {
        if (request.name.trim().isEmpty || before != null) {
          throw ChangeFailure.invalidInput;
        }
        return ChangePreview._(
          request,
          null,
          now,
          request.criteria,
          request.start.resolve(now),
          1,
        );
      }
      if (before == null || before.id != request.id) {
        throw ChangeFailure.missingConstant;
      }
      if (now < before.createdAt) throw ChangeFailure.untrustedTime;
      final last = before.criteriaVersions.last;
      if (before.criteriaVersions.first.effectiveAt != before.activationAt) {
        throw ChangeFailure.inconsistentHistory;
      }
      final current = before.effectiveAt(now);
      if (request is UpdateDetails) {
        if (request.name?.trim().isEmpty ?? false) {
          throw ChangeFailure.invalidInput;
        }
        bool unchanged(Field? patch, String? value) =>
            patch == null || patch.value == value;
        if ((request.name == null || request.name == before.name) &&
            unchanged(request.description, before.description) &&
            unchanged(request.colorKey, before.colorKey) &&
            unchanged(request.iconKey, before.iconKey)) {
          throw ChangeFailure.unchanged;
        }
        return ChangePreview._(
          request,
          before,
          now,
          Criteria.from(current ?? before.criteriaVersions.first),
          now,
          null,
        );
      }
      if (request is UpdateInitial) {
        if (current != null) throw ChangeFailure.alreadyActive;
        if (last.versionNo != 1) throw ChangeFailure.inconsistentHistory;
        final at = request.start?.resolve(now) ?? before.activationAt;
        final proposed = request.criteria ?? Criteria.from(last);
        if (at == before.activationAt && proposed.sameAs(Criteria.from(last))) {
          throw ChangeFailure.unchanged;
        }
        return ChangePreview._(request, before, now, proposed, at, 1);
      }
      if (current == null) throw ChangeFailure.notActive;
      final active = Criteria.from(current);
      if (request is ScheduleCriteria) {
        if (before.futureAt(now) != null) throw ChangeFailure.pendingExists;
        if (request.criteria.sameAs(active)) throw ChangeFailure.unchanged;
        if (before.lastVersionNo >= maxSafeInteger) {
          throw ChangeFailure.invalidInput;
        }
        final at = LogicalCalendar.nextSafeBoundary(
          now,
          current.recurrence.type,
        );
        LogicalCalendar.checkInstant(at);
        return ChangePreview._(
          request,
          before,
          now,
          request.criteria,
          at,
          before.lastVersionNo + 1,
        );
      }
      final number = request is EditFuture
          ? request.version
          : (request as CancelCriteria).version;
      if (number <= 1 || number != before.futureAt(now)?.versionNo) {
        throw ChangeFailure.wrongVersion;
      }
      if (request is EditFuture) {
        if (request.criteria.sameAs(active) ||
            request.criteria.sameAs(Criteria.from(last))) {
          throw ChangeFailure.unchanged;
        }
        return ChangePreview._(
          request,
          before,
          now,
          request.criteria,
          last.effectiveAt,
          number,
        );
      }
      return ChangePreview._(request, before, now, active, now, number);
    } on ArgumentError {
      throw ChangeFailure.invalidInput;
    } on FormatException {
      throw ChangeFailure.invalidInput;
    }
  }
}
