import 'dart:io';

import 'package:app/core/database/local_database.dart';
import 'package:app/core/database/local_outbox.dart';
import 'package:app/core/time/logical_calendar.dart';
import 'package:app/core/time/mod_recurrence.dart';
import 'package:app/features/daily_constants/models/mod_constant_change.dart';
import 'package:app/features/daily_constants/models/domain_validation.dart';
import 'package:app/features/daily_constants/models/mod_daily_record.dart';
import 'package:app/features/daily_constants/models/mod_measurement.dart';
import 'package:app/features/daily_constants/models/recording_request.dart';
import 'package:app/features/daily_constants/repositories/daily_constants_repository.dart';
import 'package:app/features/daily_constants/services/daily_constants_service.dart';
import 'package:drift/native.dart';
import 'package:test/test.dart';

import '../repositories/fixtures.dart';

void main() {
  late LocalDatabase db;
  late DailyConstantsRepository repo;
  late DailyConstantsService service;
  late TestClock clock;
  setUp(() async {
    db = await LocalDatabase.open(NativeDatabase.memory());
    addTearDown(db.close);
    repo = DailyConstantsRepository(db);
    clock = TestClock(now);
    service = DailyConstantsService(repo, clock);
    await repo.insertConstant(fixture(), LocalOperation('create'));
  });
  RecordingRequest req(
    String op,
    RecordingAction action,
    Object? value, {
    String? unit = 'صفحة',
  }) => RecordingRequest(
    operationId: op,
    constantId: id,
    date: date,
    action: action,
    value: value,
    unit: unit,
  );
  test(
    'service stores totals, retries safely and derives final result',
    () async {
      await service.record(req('set', RecordingAction.setValue, 0));
      final original = (await db.select(db.dailyRecords).get()).single;
      expect(original.actualValue, 0);
      await service.record(req('add', RecordingAction.adjustValue, 2));
      await service.record(req('add', RecordingAction.adjustValue, 2));
      final current = (await db.select(db.dailyRecords).get()).single;
      expect(current.actualValue, 2);
      expect(current.recordedAt, original.recordedAt);
      expect(
        (await db.select(db.syncOutbox).get()).where(
          (e) => e.operationId == 'add',
        ),
        hasLength(1),
      );
      expect(
        (await service.evaluateDay(id, date)).status,
        ObligationStatus.completed,
      );
      expect((await service.evaluateDay(id, date)).officialCredit, isFalse);
      clock.instant = LogicalCalendar.dayEnd(date);
      expect((await service.evaluateDay(id, date)).officialCredit, isTrue);
      await expectLater(
        service.record(req('add', RecordingAction.adjustValue, 1)),
        throwsA(StorageFailure.operationMismatch),
      );
    },
  );
  test('invalid values and interrupted outbox roll back the fact', () async {
    await expectLater(
      service.record(req('negative', RecordingAction.setValue, -1)),
      throwsA(ChangeFailure.invalidInput),
    );
    expect(await db.select(db.dailyRecords).get(), isEmpty);
    await db.customStatement(
      "CREATE TEMP TRIGGER reject_outbox BEFORE INSERT ON sync_outbox WHEN NEW.operation_id = 'fail' BEGIN SELECT RAISE(ABORT,'private'); END",
    );
    await expectLater(
      service.record(req('fail', RecordingAction.setValue, 2)),
      throwsA(StorageFailure.write),
    );
    expect(await db.select(db.dailyRecords).get(), isEmpty);
    expect(
      (await db.select(db.syncOutbox).get()).where(
        (e) => e.operationId == 'fail',
      ),
      isEmpty,
    );
  });
  test('rejects untrusted clock and future day', () async {
    await service.record(req('ok', RecordingAction.setValue, 2));
    clock.instant = midnight - 1;
    await expectLater(
      service.record(req('rollback', RecordingAction.setValue, 1)),
      throwsA(ChangeFailure.untrustedTime),
    );
    clock.instant = now;
    final future = RecordingRequest(
      operationId: 'future',
      constantId: id,
      date: LogicalCalendar.addDays(date, 1),
      action: RecordingAction.setValue,
      value: 1,
      unit: 'صفحة',
    );
    await expectLater(
      service.record(future),
      throwsA(ChangeFailure.invalidInput),
    );
  });
  test('time occurrence is explicit and cannot be in the future', () async {
    await repo.insertConstant(
      fixture(key: otherId, measure: Measurement.time(TimeComparison.at, 0)),
      LocalOperation('time-parent'),
    );
    RecordingRequest time(int instant, String op) => RecordingRequest(
      operationId: op,
      constantId: otherId,
      date: date,
      action: RecordingAction.setValue,
      value: instant,
    );
    await expectLater(
      service.record(time(now + 1, 'future-time')),
      throwsA(ChangeFailure.invalidInput),
    );
    await service.record(time(midnight + 39999, 'time'));
    expect(
      (await service.evaluateDay(otherId, date)).status,
      ObligationStatus.completed,
    );
  });
  test('explicit false and excuse coexist and are reevaluated', () async {
    await repo.insertConstant(
      fixture(key: otherId, measure: const Measurement.boolean()),
      LocalOperation('bool-parent'),
    );
    RecordingRequest boolean(String op, bool value) => RecordingRequest(
      operationId: op,
      constantId: otherId,
      date: date,
      action: RecordingAction.setValue,
      value: value,
    );
    await service.record(boolean('false', false));
    await service.record(
      const RecordingRequest(
        operationId: 'excuse',
        constantId: otherId,
        date: date,
        action: RecordingAction.saveExcuse,
      ),
    );
    expect(
      (await service.evaluateDay(otherId, date)).status,
      ObligationStatus.excused,
    );
    await service.record(boolean('true', true));
    expect(
      (await service.evaluateDay(otherId, date)).status,
      ObligationStatus.completed,
    );
    expect(await repo.excuse(otherId, date), isNotNull);
  });
  test(
    'abstinence confirmation requires period closure and preserves violation',
    () async {
      await repo.insertConstant(
        fixture(key: otherId, measure: const Measurement.abstinence()),
        LocalOperation('abstain-parent'),
      );
      await service.record(
        const RecordingRequest(
          operationId: 'violation',
          constantId: otherId,
          date: date,
          action: RecordingAction.setViolation,
          value: true,
        ),
      );
      const confirm = RecordingRequest(
        operationId: 'confirm',
        constantId: otherId,
        date: date,
        action: RecordingAction.confirmAbstinence,
      );
      await expectLater(
        service.record(confirm),
        throwsA(ChangeFailure.invalidInput),
      );
      expect(
        (await service.evaluateDay(otherId, date)).abstinenceWarning,
        isTrue,
      );
      clock.instant = LogicalCalendar.dayEnd(date);
      await service.record(confirm);
      expect(
        (await service.evaluateDay(otherId, date)).status,
        ObligationStatus.missed,
      );
    },
  );
  test(
    'partial activation requires acknowledgment for numeric value',
    () async {
      final create = CreateConstant(
        'partial-parent',
        'test',
        Criteria(
          Measurement.count(NumericComparison.atLeast, 5, unit: 'unit'),
          const Recurrence.daily(),
        ),
        start: const Start.today(),
      );
      final preview = await service.preview(create);
      final newId = (await service.createConstant(
        create,
        confirmed: preview,
      )).id;
      RecordingRequest entry(bool accepted, String op) => RecordingRequest(
        operationId: op,
        constantId: newId,
        date: date,
        action: RecordingAction.setValue,
        value: 5,
        unit: 'unit',
        confirmAfterActivation: accepted,
      );
      await expectLater(
        service.record(entry(false, 'no-consent')),
        throwsA(ChangeFailure.confirmationRequired),
      );
      await service.record(entry(true, 'consent'));
      expect(
        (await service.evaluateDay(newId, date)).status,
        ObligationStatus.completed,
      );
    },
  );
  test('time on activation day rejects events before activation', () async {
    final create = CreateConstant(
      'partial-time-parent',
      'test',
      Criteria(
        Measurement.time(TimeComparison.after, 0),
        const Recurrence.daily(),
      ),
      start: const Start.today(),
    );
    final preview = await service.preview(create);
    final newId = (await service.createConstant(create, confirmed: preview)).id;
    await expectLater(
      service.setDailyValue(
        operationId: 'before-activation',
        id: newId,
        date: date,
        value: now - 1,
      ),
      throwsA(ChangeFailure.invalidInput),
    );
  });
  test(
    'file reopen retains original criteria, record, and operation receipt',
    () async {
      final folder = await Directory.systemTemp.createTemp(
        'thawabiti_recording_',
      );
      addTearDown(() => folder.delete(recursive: true));
      final file = File('${folder.path}/synthetic.sqlite');
      var stored = await LocalDatabase.open(NativeDatabase(file));
      var repository = DailyConstantsRepository(stored);
      final localClock = TestClock(now);
      var api = DailyConstantsService(repository, localClock);
      await repository.insertConstant(fixture(), LocalOperation('file-parent'));
      const request = RecordingRequest(
        operationId: 'file-entry',
        constantId: id,
        date: date,
        action: RecordingAction.adjustValue,
        value: 3,
        unit: 'صفحة',
      );
      await api.record(request);
      await stored.close();
      stored = await LocalDatabase.open(NativeDatabase(file));
      addTearDown(stored.close);
      repository = DailyConstantsRepository(stored);
      api = DailyConstantsService(repository, localClock);
      await api.record(request);
      final criteria = (await repository.constant(id))!.criteriaVersions.single;
      expect((await repository.record(criteria, date))!.numericValue, 3);
      expect(
        (await stored.select(stored.syncOutbox).get()).where(
          (e) => e.operationId == 'file-entry',
        ),
        hasLength(1),
      );
      expect(
        (await api.evaluateDay(id, date)).status,
        ObligationStatus.completed,
      );
    },
  );
  test(
    'service derives weekly quota from recorded facts after reopening boundary',
    () async {
      await repo.insertConstant(
        fixture(
          key: otherId,
          measure: const Measurement.boolean(),
          recurrence: Recurrence.weeklyQuota(1),
        ),
        LocalOperation('quota-parent'),
      );
      await service.setDailyValue(
        operationId: 'quota-day',
        id: otherId,
        date: date,
        value: true,
      );
      var result = (await service.evaluateWeek(otherId, date))!;
      expect(result.status, ObligationStatus.pending);
      expect(result.completedDays, 1);
      expect(result.officialCredit, isFalse);
      clock.instant = LogicalCalendar.weekEnd(date);
      result = (await service.evaluateWeek(otherId, date))!;
      expect(result.status, ObligationStatus.completed);
      expect(result.officialCredit, isTrue);
      clock.instant = now;
      result = (await service.evaluateWeek(otherId, date))!;
      expect(result.status, ObligationStatus.completed);
    },
  );
  test(
    'duration and quantity enforce exact integers, limits and units',
    () async {
      await repo.insertConstant(
        fixture(
          key: otherId,
          measure: Measurement.quantity(
            NumericComparison.atLeast,
            2,
            unit: 'mL',
          ),
        ),
        LocalOperation('quantity-parent'),
      );
      await expectLater(
        service.setDailyValue(
          operationId: 'wrong-unit',
          id: otherId,
          date: date,
          value: 2,
          unit: 'm',
        ),
        throwsA(ChangeFailure.invalidInput),
      );
      await expectLater(
        service.setDailyValue(
          operationId: 'fraction',
          id: otherId,
          date: date,
          value: 0.5,
          unit: 'mL',
        ),
        throwsA(ChangeFailure.invalidInput),
      );
      await service.setDailyValue(
        operationId: 'maximum',
        id: otherId,
        date: date,
        value: maxSafeInteger,
        unit: 'mL',
      );
      await expectLater(
        service.adjustDailyValue(
          operationId: 'overflow',
          id: otherId,
          date: date,
          delta: 1,
          unit: 'mL',
        ),
        throwsA(ChangeFailure.invalidInput),
      );
      expect(
        (await repo.record(
          (await repo.constant(otherId))!.criteriaVersions.single,
          date,
        ))!.numericValue,
        maxSafeInteger,
      );
      final durationId = '00000000-0000-4000-8000-000000000003';
      await repo.insertConstant(
        fixture(
          key: durationId,
          measure: Measurement.duration(NumericComparison.atMost, 60000),
        ),
        LocalOperation('duration-parent'),
      );
      await service.setDailyValue(
        operationId: 'duration',
        id: durationId,
        date: date,
        value: 60000,
      );
      expect(
        (await service.evaluateDay(durationId, date)).status,
        ObligationStatus.completed,
      );
    },
  );
  test(
    'fact failure rolls back checkpoint and outbox and permits retry',
    () async {
      await db.customStatement(
        "CREATE TEMP TRIGGER reject_fact BEFORE INSERT ON daily_records BEGIN SELECT RAISE(ABORT,'private'); END",
      );
      await expectLater(
        service.setDailyValue(
          operationId: 'fact-failure',
          id: id,
          date: date,
          value: 1,
          unit: 'صفحة',
        ),
        throwsA(StorageFailure.write),
      );
      expect(await repo.checkpoint(), isNull);
      expect(
        (await db.select(db.syncOutbox).get()).where(
          (e) => e.operationId == 'fact-failure',
        ),
        isEmpty,
      );
      await db.customStatement('DROP TRIGGER reject_fact');
      await service.setDailyValue(
        operationId: 'fact-failure',
        id: id,
        date: date,
        value: 1,
        unit: 'صفحة',
      );
      expect(
        (await service.evaluateDay(id, date)).status,
        ObligationStatus.completed,
      );
    },
  );
  test('retry rejects an operation from an earlier data generation', () async {
    final request = req('generation-entry', RecordingAction.adjustValue, 1);
    await service.record(request);
    await db
        .into(db.syncMetadata)
        .insertOnConflictUpdate(
          MetadataRow(
            metadataKey: 'current_generation',
            metadataValue: '"new-generation"',
            updatedAt: now,
          ),
        );
    await expectLater(
      service.record(request),
      throwsA(StorageFailure.operationMismatch),
    );
    expect((await db.select(db.dailyRecords).get()).single.actualValue, 1);
  });
  test(
    'concurrent adjustments serialize and subtraction cannot go negative',
    () async {
      await service.record(req('initial', RecordingAction.setValue, 2));
      await Future.wait([
        service.record(req('plus', RecordingAction.adjustValue, 3)),
        service.record(req('minus', RecordingAction.adjustValue, -1)),
      ]);
      expect((await db.select(db.dailyRecords).get()).single.actualValue, 4);
      await expectLater(
        service.record(req('too-small', RecordingAction.adjustValue, -5)),
        throwsA(ChangeFailure.invalidInput),
      );
      expect((await db.select(db.dailyRecords).get()).single.actualValue, 4);
    },
  );
  test(
    'future quota evaluation does not advance checkpoint or enqueue operations',
    () async {
      await repo.insertConstant(
        fixture(
          key: otherId,
          measure: const Measurement.boolean(),
          recurrence: Recurrence.weeklyQuota(2),
        ),
        LocalOperation('future-parent'),
      );
      final before = await db.select(db.syncOutbox).get();
      final result = await service.evaluateWeek(
        otherId,
        LogicalCalendar.addDays(date, 7),
      );
      expect(result, isNull);
      expect(await repo.checkpoint(), isNull);
      expect(await db.select(db.syncOutbox).get(), hasLength(before.length));
      expect(await db.select(db.dailyRecords).get(), isEmpty);
    },
  );
  test('duration conversion and retry preserve exact milliseconds', () async {
    await repo.insertConstant(
      fixture(
        key: otherId,
        measure: Measurement.duration(NumericComparison.atLeast, 1),
      ),
      LocalOperation('duration-conversion-parent'),
    );
    await service.setDailyValue(
      operationId: 'hours',
      id: otherId,
      date: date,
      value: '1.5',
      unit: 'h',
    );
    await service.adjustDailyValue(
      operationId: 'subtract',
      id: otherId,
      date: date,
      delta: '-30',
      unit: 'min',
    );
    await service.adjustDailyValue(
      operationId: 'subtract',
      id: otherId,
      date: date,
      delta: '-30',
      unit: 'min',
    );
    final original = (await repo.constant(otherId))!.criteriaVersions.single;
    expect((await repo.record(original, date))!.numericValue, 3600000);
    await expectLater(
      service.setDailyValue(
        operationId: 'fraction-ms',
        id: otherId,
        date: date,
        value: '0.1',
        unit: 'ms',
      ),
      throwsA(ChangeFailure.invalidInput),
    );
    await expectLater(
      service.setDailyValue(
        operationId: 'bad-unit',
        id: otherId,
        date: date,
        value: 1,
        unit: 'day',
      ),
      throwsA(ChangeFailure.invalidInput),
    );
  });
  test(
    'quantity conversion persists, retries, subtracts and preserves identity',
    () async {
      await repo.insertConstant(
        fixture(
          key: otherId,
          measure: Measurement.quantity(
            NumericComparison.atLeast,
            1,
            unit: 'mL',
          ),
        ),
        LocalOperation('quantity-conversion-parent'),
      );
      await service.setDailyValue(
        operationId: 'liters',
        id: otherId,
        date: date,
        value: '1.25',
        unit: 'L',
      );
      final first = (await db.select(db.dailyRecords).get()).single;
      await service.adjustDailyValue(
        operationId: 'sub-liters',
        id: otherId,
        date: date,
        delta: '-0.25',
        unit: 'L',
      );
      await service.adjustDailyValue(
        operationId: 'sub-liters',
        id: otherId,
        date: date,
        delta: '-0.25',
        unit: 'L',
      );
      final record = (await db.select(db.dailyRecords).get()).single;
      expect(record.actualValue, 1000);
      expect(record.recordedAt, first.recordedAt);
      expect(
        (await service.evaluateDay(otherId, date)).status,
        ObligationStatus.completed,
      );
      await expectLater(
        service.setDailyValue(
          operationId: 'inexact',
          id: otherId,
          date: date,
          value: '0.0001',
          unit: 'L',
        ),
        throwsA(ChangeFailure.invalidInput),
      );
      await expectLater(
        service.setDailyValue(
          operationId: 'incompatible',
          id: otherId,
          date: date,
          value: 1,
          unit: 'm',
        ),
        throwsA(ChangeFailure.invalidInput),
      );
    },
  );
}
