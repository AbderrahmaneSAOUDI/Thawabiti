import 'package:app/core/database/local_database.dart';
import 'package:app/core/time/mod_recurrence.dart';

import '../models/mod_criteria_version.dart';
import '../models/mod_daily_constant.dart';
import '../models/mod_daily_excuse.dart';
import '../models/mod_daily_record.dart';
import '../models/mod_lifecycle_transition.dart';
import '../models/mod_measurement.dart';

ConstantRow constantRow(DailyConstant value) => ConstantRow(
  id: value.id,
  name: value.name,
  description: value.description,
  colorKey: value.colorKey,
  iconKey: value.iconKey,
  activationAt: value.activationAt,
  lastVersionNo: value.lastVersionNo,
  createdAt: value.createdAt,
  updatedAt: value.updatedAt,
);

DailyConstant constantFrom(ConstantRow row, List<CriteriaRow> history) =>
    DailyConstant(
      id: row.id,
      name: row.name,
      description: row.description,
      colorKey: row.colorKey,
      iconKey: row.iconKey,
      activationAt: row.activationAt,
      lastVersionNo: row.lastVersionNo,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      criteriaVersions: history.map(criteriaFrom).toList(),
    );

CriteriaRow criteriaRow(CriteriaVersion value) {
  final measure = value.measurement;
  return CriteriaRow(
    constantId: value.constantId,
    versionNo: value.versionNo,
    measurementType: measure.type.name,
    comparisonType:
        measure.comparison?.name ?? measure.timeTarget?.comparison.name,
    targetValue: measure.targetValue,
    targetMinute: measure.timeTarget?.minute,
    unit: measure.unit,
    recurrenceType: value.recurrence.type.name,
    weekdaysMask: value.recurrence.weekdaysMask,
    weeklyQuota: value.recurrence.weeklyQuota,
    effectiveAt: value.effectiveAt,
    createdAt: value.createdAt,
    updatedAt: value.updatedAt,
  );
}

CriteriaVersion criteriaFrom(CriteriaRow row) {
  NumericComparison comparison() =>
      NumericComparison.values.byName(row.comparisonType!);
  return CriteriaVersion(
    constantId: row.constantId,
    versionNo: row.versionNo,
    measurement: switch (MeasurementType.values.byName(row.measurementType)) {
      MeasurementType.boolean => const Measurement.boolean(),
      MeasurementType.abstinence => const Measurement.abstinence(),
      MeasurementType.count => Measurement.count(
        comparison(),
        row.targetValue!,
        unit: row.unit!,
      ),
      MeasurementType.quantity => Measurement.quantity(
        comparison(),
        row.targetValue!,
        unit: row.unit!,
      ),
      MeasurementType.duration => Measurement.duration(
        comparison(),
        row.targetValue!,
      ),
      MeasurementType.time => Measurement.time(
        TimeComparison.values.byName(row.comparisonType!),
        row.targetMinute!,
      ),
    },
    recurrence: switch (RecurrenceType.values.byName(row.recurrenceType)) {
      RecurrenceType.daily => const Recurrence.daily(),
      RecurrenceType.specificDays => Recurrence.specificDays(row.weekdaysMask!),
      RecurrenceType.weeklyQuota => Recurrence.weeklyQuota(row.weeklyQuota!),
    },
    effectiveAt: row.effectiveAt,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
  );
}

int? _bit(bool? value) => value == null ? null : (value ? 1 : 0);

RecordRow recordRow(DailyRecord value) => RecordRow(
  constantId: value.constantId,
  logicalDate: value.logicalDate,
  measurementType: value.measurementType.name,
  actualValue: _bit(value.booleanValue) ?? value.numericValue,
  occurredAt: value.occurredAt,
  violationRecorded: _bit(value.violationRecorded),
  abstinenceConfirmedAt: value.abstinenceConfirmedAt,
  recordedAt: value.recordedAt,
  updatedAt: value.updatedAt,
);

/// The caller supplies the original criteria. Resolving eligibility and
/// applicable history is outside the persistence layer.
DailyRecord recordFrom(RecordRow row, CriteriaVersion criteria) {
  if (row.constantId != criteria.constantId ||
      row.measurementType != criteria.measurement.type.name) {
    throw StorageFailure.read;
  }
  final boolean = criteria.measurement.type == MeasurementType.boolean;
  return DailyRecord(
    criteria: criteria,
    logicalDate: row.logicalDate,
    booleanValue: boolean ? row.actualValue == 1 : null,
    numericValue: boolean ? null : row.actualValue,
    occurredAt: row.occurredAt,
    violationRecorded: row.violationRecorded == null
        ? null
        : row.violationRecorded == 1,
    abstinenceConfirmedAt: row.abstinenceConfirmedAt,
    recordedAt: row.recordedAt,
    updatedAt: row.updatedAt,
  );
}

ExcuseRow excuseRow(DailyExcuse value) => ExcuseRow(
  constantId: value.constantId,
  logicalDate: value.logicalDate,
  reason: value.reason,
  recordedAt: value.recordedAt,
  updatedAt: value.updatedAt,
);

DailyExcuse excuseFrom(ExcuseRow row) => DailyExcuse(
  constantId: row.constantId,
  logicalDate: row.logicalDate,
  reason: row.reason,
  recordedAt: row.recordedAt,
  updatedAt: row.updatedAt,
);

TransitionRow transitionRow(LifecycleTransition value) => TransitionRow(
  constantId: value.constantId,
  transitionNo: value.transitionNo,
  targetState: value.targetState.name,
  occurredAt: value.occurredAt,
  reason: value.reason,
);

LifecycleTransition transitionFrom(TransitionRow row) => LifecycleTransition(
  constantId: row.constantId,
  transitionNo: row.transitionNo,
  targetState: LifecycleState.values.byName(row.targetState),
  occurredAt: row.occurredAt,
  reason: row.reason,
);
