import 'package:app/core/time/clock.dart';
import 'package:app/core/time/logical_calendar.dart';
import 'package:app/core/time/mod_recurrence.dart';
import 'package:app/features/daily_constants/models/mod_criteria_version.dart';
import 'package:app/features/daily_constants/models/mod_daily_constant.dart';
import 'package:app/features/daily_constants/models/mod_daily_record.dart';
import 'package:app/features/daily_constants/models/mod_measurement.dart';

const id = '00000000-0000-4000-8000-000000000001';
const otherId = '00000000-0000-4000-8000-000000000002';
const date = '2026-12-19';
final midnight = LogicalCalendar.dayStart(date);
final now = midnight + 40000;

DailyConstant fixture({
  String key = id,
  Measurement? measure,
  Recurrence recurrence = const Recurrence.daily(),
  bool history = false,
}) {
  CriteriaVersion version(int number) => CriteriaVersion(
    constantId: key,
    versionNo: number,
    measurement:
        measure ??
        Measurement.count(NumericComparison.atLeast, 1, unit: 'صفحة'),
    recurrence: recurrence,
    effectiveAt: midnight + (number - 1) * Duration.millisecondsPerDay,
    createdAt: midnight,
    updatedAt: now,
  );
  return DailyConstant(
    id: key,
    name: 'قراءة تجريبية',
    description: 'مثال',
    iconKey: 'book',
    activationAt: midnight,
    lastVersionNo: history ? 4 : 1,
    createdAt: midnight - 1,
    updatedAt: now,
    criteriaVersions: [version(1), if (history) version(3)],
  );
}

DailyRecord total(DailyConstant parent, int number, {int? updatedAt}) =>
    DailyRecord(
      criteria: parent.criteriaVersions.first,
      logicalDate: date,
      recordedAt: now,
      updatedAt: updatedAt ?? now,
      numericValue: number,
    );

final class TestClock implements Clock {
  TestClock(this.instant);
  int instant;
  int readings = 0;
  @override
  int nowUtcMs() {
    readings++;
    return instant;
  }
}
