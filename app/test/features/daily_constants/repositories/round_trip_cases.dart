import 'dart:convert';

import 'package:app/core/database/local_database.dart';
import 'package:app/core/database/local_outbox.dart';
import 'package:app/core/time/mod_recurrence.dart';
import 'package:app/features/daily_constants/models/domain_validation.dart';
import 'package:app/features/daily_constants/models/mod_daily_record.dart';
import 'package:app/features/daily_constants/models/mod_measurement.dart';
import 'package:app/features/daily_constants/repositories/daily_constants_repository.dart';
import 'package:drift/native.dart';
import 'package:test/test.dart';

import 'fixtures.dart';

void main() {
  late LocalDatabase db;
  late DailyConstantsRepository repo;
  setUp(() async {
    db = await LocalDatabase.open(NativeDatabase.memory());
    addTearDown(db.close);
    repo = DailyConstantsRepository(db);
  });

  final measures = [
    const Measurement.boolean(),
    Measurement.count(NumericComparison.atLeast, maxSafeInteger, unit: 'صفحة'),
    Measurement.duration(NumericComparison.atMost, 0),
    Measurement.quantity(
      NumericComparison.exactly,
      maxSafeInteger - 1,
      unit: 'mL',
    ),
    Measurement.time(TimeComparison.at, 1439),
    const Measurement.abstinence(),
  ];
  final schedules = [
    const Recurrence.daily(),
    Recurrence.specificDays(65),
    Recurrence.weeklyQuota(7),
  ];

  for (final (i, measure) in measures.indexed) {
    test(
      'AC03: round-trip ${measure.type.name} and its nullable fields',
      () async {
        final schedule = schedules[i % 3];
        final parent = fixture(measure: measure, recurrence: schedule);
        await repo.insertConstant(parent, LocalOperation('create'));
        final criteria = (await repo.constant(id))!.criteriaVersions.single;
        final stored = criteria.measurement;
        expect(stored.type, measure.type);
        expect(stored.unit, measure.unit);
        expect(stored.comparison, measure.comparison);
        expect(stored.targetValue, measure.targetValue);
        expect(stored.timeTarget?.minute, measure.timeTarget?.minute);
        expect(stored.timeTarget?.comparison, measure.timeTarget?.comparison);
        expect(criteria.recurrence.type, schedule.type);
        expect(criteria.recurrence.weekdaysMask, schedule.weekdaysMask);
        expect(criteria.recurrence.weeklyQuota, schedule.weeklyQuota);
        expect(await repo.record(criteria, date), isNull);
        final record = DailyRecord(
          criteria: criteria,
          logicalDate: date,
          recordedAt: now,
          updatedAt: midnight + 86400000,
          booleanValue: i == 0 ? false : null,
          numericValue: measure.targetValue,
          occurredAt: i == 4 ? now - 1 : null,
          violationRecorded: i == 5 ? true : null,
          abstinenceConfirmedAt: i == 5 ? midnight + 86400000 : null,
        );
        await repo.putRecord(record, LocalOperation('save'));
        final result = (await repo.record(criteria, date))!;
        expect(result.logicalDate, date);
        expect(result.recordedAt, now);
        expect(result.updatedAt, record.updatedAt);
        expect(result.booleanValue, record.booleanValue);
        expect(result.numericValue, record.numericValue);
        expect(result.occurredAt, record.occurredAt);
        expect(result.violationRecorded, record.violationRecorded);
        expect(result.abstinenceConfirmedAt, record.abstinenceConfirmedAt);
        expect(
          (await db.select(db.dailyRecords).getSingle()).actualValue,
          i == 0 ? 0 : record.numericValue,
        );
      },
    );
  }

  test(
    'exact integer path through SQLite, Drift and JSON, including zero',
    () async {
      final parent = fixture();
      await repo.insertConstant(parent, LocalOperation('create'));
      for (final n in [
        0,
        1,
        123456,
        maxSafeInteger - 2,
        maxSafeInteger - 1,
        maxSafeInteger,
      ]) {
        await repo.putRecord(total(parent, n), LocalOperation('save-$n'));
        expect(
          (await repo.record(
            parent.criteriaVersions.first,
            date,
          ))!.numericValue,
          n,
        );
        final sql = await db
            .customSelect(
              'SELECT typeof(actual_value) AS kind FROM daily_records',
            )
            .getSingle();
        expect(sql.read<String>('kind'), 'integer');
        final row = await (db.select(
          db.syncOutbox,
        )..where((o) => o.operationId.equals('save-$n'))).getSingle();
        final value = jsonDecode(row.payload)['actual_value'];
        expect(value, isA<int>());
        expect(value, n);
      }
    },
  );

  test(
    'SQL rejects invalid dates, mismatched fields, nulls and inexact numbers',
    () async {
      final parent = fixture();
      await repo.insertConstant(parent, LocalOperation('create'));
      await repo.putRecord(total(parent, 4), LocalOperation('save'));
      for (final value in [
        null,
        -1,
        maxSafeInteger + 1,
        1.25,
        'bad',
        double.infinity,
        double.nan,
      ]) {
        for (final field in [
          'daily_records SET actual_value',
          'criteria_versions SET target_value',
        ]) {
          await expectLater(
            db.customStatement('UPDATE $field = ?', [value]),
            throwsA(isA<SqliteException>()),
          );
        }
      }
      for (final invalid in [
        '2026-02-29',
        '2026-04-31',
        '0000-01-01',
        '2026-1-10',
        'not-a-date',
        '2026-12-20',
      ]) {
        await expectLater(
          db.customStatement('UPDATE daily_records SET logical_date=?', [
            invalid,
          ]),
          throwsA(isA<SqliteException>()),
        );
      }
      for (final set in [
        "measurement_type='boolean'",
        'occurred_at=1',
        'violation_recorded=0',
        'abstinence_confirmed_at=0',
      ]) {
        await expectLater(
          db.customStatement('UPDATE daily_records SET $set'),
          throwsA(isA<SqliteException>()),
        );
      }
      expect(
        (await repo.record(parent.criteriaVersions.single, date))!.numericValue,
        4,
      );
    },
  );

  test(
    'invalid target and recurrence combinations fail at the SQL boundary',
    () async {
      await repo.insertConstant(fixture(), LocalOperation('create'));
      for (final set in [
        "recurrence_type='specificDays'",
        "recurrence_type='specificDays', weekdays_mask=128",
        "recurrence_type='specificDays', weekdays_mask=0",
        "recurrence_type='weeklyQuota',weekly_quota=8",
        'weekly_quota=1',
        'unit=NULL',
        "unit=' '",
        'target_value=0',
        'comparison_type=NULL',
        "measurement_type='time',comparison_type='before',target_value=NULL,target_minute=0,unit=NULL",
        "measurement_type='time',comparison_type='at',target_value=NULL,target_minute=1440,unit=NULL",
      ]) {
        await expectLater(
          db.customStatement('UPDATE criteria_versions SET $set'),
          throwsA(isA<SqliteException>()),
        );
      }
    },
  );

  test('unique criteria keys, effective times and daily fact keys', () async {
    final parent = fixture(history: true);
    await repo.insertConstant(parent, LocalOperation('create'));
    await repo.putRecord(total(parent, 1), LocalOperation('record'));
    for (final table in [
      'daily_constants',
      'criteria_versions',
      'daily_records',
    ]) {
      await expectLater(
        db.customStatement('INSERT INTO $table SELECT * FROM $table'),
        throwsA(isA<SqliteException>()),
      );
    }
    await expectLater(
      db.customStatement(
        'UPDATE criteria_versions SET effective_at=? WHERE version_no=3',
        [midnight],
      ),
      throwsA(isA<SqliteException>()),
    );
    await expectLater(
      db.customStatement("UPDATE daily_constants SET id='wrong'"),
      throwsA(isA<SqliteException>()),
    );
  });
}
