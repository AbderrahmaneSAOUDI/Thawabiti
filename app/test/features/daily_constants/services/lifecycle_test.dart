import 'package:app/core/database/local_database.dart';
import 'package:app/core/database/local_outbox.dart';
import 'package:app/core/time/mod_recurrence.dart';
import 'package:app/features/daily_constants/models/mod_constant_change.dart';
import 'package:app/features/daily_constants/models/mod_daily_record.dart';
import 'package:app/features/daily_constants/models/mod_lifecycle_transition.dart';
import 'package:app/features/daily_constants/models/mod_measurement.dart';
import 'package:app/features/daily_constants/repositories/daily_constants_repository.dart';
import 'package:app/features/daily_constants/services/daily_constants_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../repositories/fixtures.dart';

void main() {
  test(
    'lifecycle write rolls back together with checkpoint and outbox',
    () async {
      final db = await LocalDatabase.open(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = DailyConstantsRepository(db);
      final service = DailyConstantsService(repo, TestClock(now));
      await repo.insertConstant(fixture(), LocalOperation('parent'));
      await db.customStatement(
        "CREATE TEMP TRIGGER reject_transition BEFORE INSERT ON lifecycle_transitions BEGIN SELECT RAISE(ABORT,'test'); END",
      );
      await expectLater(
        service.changeLifecycle(
          operationId: 'pause-failed',
          id: id,
          target: LifecycleState.paused,
        ),
        throwsA(StorageFailure.write),
      );
      expect(await repo.transitions(id), isEmpty);
      expect(await repo.checkpoint(), isNull);
      expect(
        (await db.select(db.syncOutbox).get()).map((row) => row.operationId),
        ['parent'],
      );
      await db.customStatement('DROP TRIGGER reject_transition');
      await service.changeLifecycle(
        operationId: 'pause-failed',
        id: id,
        target: LifecycleState.paused,
      );
      expect(await repo.transitions(id), hasLength(1));
    },
  );
  test('closed quota is rederived after correction and removal', () async {
    final db = await LocalDatabase.open(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = DailyConstantsRepository(db);
    final clock = TestClock(now + 8 * Duration.millisecondsPerDay);
    final service = DailyConstantsService(repo, clock);
    await repo.insertConstant(
      fixture(recurrence: Recurrence.weeklyQuota(1)),
      LocalOperation('parent'),
    );
    expect(
      (await service.evaluateWeek(id, date))!.status,
      ObligationStatus.missed,
    );
    await service.setDailyValue(
      operationId: 'correct-week',
      id: id,
      date: date,
      value: 1,
      unit: 'صفحة',
    );
    expect(
      (await service.evaluateWeek(id, date))!.status,
      ObligationStatus.completed,
    );
    await service.removeDailyRecord(
      operationId: 'remove-week',
      id: id,
      date: date,
    );
    expect(
      (await service.evaluateWeek(id, date))!.status,
      ObligationStatus.missed,
    );
  });
  test('archived history uses original criteria after years and reevaluates excuses', () async {
    final db = await LocalDatabase.open(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = DailyConstantsRepository(db);
    final clock = TestClock(now);
    final service = DailyConstantsService(repo, clock);
    await repo.insertConstant(fixture(), LocalOperation('parent'));
    await service.scheduleCriteriaChange(
      const ScheduleCriteria(
        'new-criteria',
        id,
        Criteria(Measurement.boolean(), Recurrence.daily()),
      ),
    );
    clock.instant += 400 * Duration.millisecondsPerDay;
    await service.changeLifecycle(
      operationId: 'archive',
      id: id,
      target: LifecycleState.archived,
    );
    expect(
      (await service.evaluateDay(id, date)).status,
      ObligationStatus.missed,
    );
    await service.saveExcuse(operationId: 'excuse', id: id, date: date);
    expect(
      (await service.evaluateDay(id, date)).status,
      ObligationStatus.excused,
    );
    await service.setDailyValue(
      operationId: 'correct',
      id: id,
      date: date,
      value: 3,
      unit: 'صفحة',
    );
    final result = await service.evaluateDay(id, date);
    expect(result.status, ObligationStatus.completed);
    expect(result.excuseEffective, isFalse);
    await service.removeDailyRecord(operationId: 'remove', id: id, date: date);
    expect(
      (await service.evaluateDay(id, date)).status,
      ObligationStatus.excused,
    );
    await service.removeExcuse(
      operationId: 'remove-excuse',
      id: id,
      date: date,
    );
    expect(
      (await service.evaluateDay(id, date)).status,
      ObligationStatus.missed,
    );
  });
  test(
    'lifecycle at midnight changes eligibility and retry identity is checked',
    () async {
      final db = await LocalDatabase.open(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = DailyConstantsRepository(db);
      final clock = TestClock(midnight + Duration.millisecondsPerDay);
      final service = DailyConstantsService(repo, clock);
      await repo.insertConstant(fixture(), LocalOperation('parent'));
      await service.changeLifecycle(
        operationId: 'pause-boundary',
        id: id,
        target: LifecycleState.paused,
      );
      final tomorrow = '2026-12-20';
      expect(
        (await repo.refreshSchedule(clock)).schedules[id]!
            .resolveDay(tomorrow)
            .structurallyEligible,
        isFalse,
      );
      clock.instant += 1;
      await service.changeLifecycle(
        operationId: 'resume',
        id: id,
        target: LifecycleState.active,
      );
      expect(
        (await repo.refreshSchedule(clock)).schedules[id]!
            .resolveDay(tomorrow)
            .structurallyEligible,
        isFalse,
      );
      await expectLater(
        service.changeLifecycle(
          operationId: 'resume',
          id: id,
          target: LifecycleState.archived,
        ),
        throwsA(StorageFailure.operationMismatch),
      );
      expect(await repo.transitions(id), hasLength(2));
    },
  );
  test(
    'local cascade requires current remote marker and rolls back on failure',
    () async {
      final db = await LocalDatabase.open(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = DailyConstantsRepository(db);
      final service = DailyConstantsService(repo, TestClock(now));
      await repo.insertConstant(fixture(), LocalOperation('parent'));
      await repo.insertConstant(fixture(key: otherId), LocalOperation('other'));
      await service.setDailyValue(
        operationId: 'record',
        id: id,
        date: date,
        value: 2,
        unit: 'صفحة',
      );
      await service.saveExcuse(operationId: 'excuse', id: id, date: date);
      await service.changeLifecycle(
        operationId: 'archive',
        id: id,
        target: LifecycleState.archived,
      );
      await expectLater(
        repo.applyCommittedConstantDeletion(id),
        throwsA(ChangeFailure.invalidInput),
      );
      await db
          .into(db.syncMetadata)
          .insert(
            MetadataRow(
              metadataKey: 'current_generation',
              metadataValue: '"generation"',
              updatedAt: now,
            ),
          );
      await db
          .into(db.syncTombstones)
          .insert(
            TombstoneRow(
              entityType: 'daily_constants',
              entityKey: id,
              deletionRevision: 1,
              operationId: 'remote-delete',
              deletedAt: now,
              dataGeneration: 'old',
            ),
          );
      await expectLater(
        repo.applyCommittedConstantDeletion(id),
        throwsA(ChangeFailure.invalidInput),
      );
      await db
          .into(db.syncTombstones)
          .insert(
            TombstoneRow(
              entityType: 'daily_constants',
              entityKey: id,
              deletionRevision: 2,
              operationId: 'remote-delete',
              deletedAt: now,
              dataGeneration: 'generation',
            ),
          );
      await db
          .into(db.syncTombstones)
          .insert(
            TombstoneRow(
              entityType: 'daily_constants',
              entityKey: otherId,
              deletionRevision: 3,
              operationId: 'other-delete',
              deletedAt: now,
              dataGeneration: 'generation',
            ),
          );
      await expectLater(
        repo.applyCommittedConstantDeletion(otherId),
        throwsA(ChangeFailure.invalidInput),
      );
      await db.customStatement(
        "CREATE TEMP TRIGGER fail_delete BEFORE DELETE ON criteria_versions BEGIN SELECT RAISE(ABORT, 'test'); END",
      );
      await expectLater(
        repo.applyCommittedConstantDeletion(id),
        throwsA(StorageFailure.write),
      );
      expect(await repo.constant(id), isNotNull);
      expect(await repo.transitions(id), hasLength(1));
      expect(
        await repo.record(fixture().criteriaVersions.first, date),
        isNotNull,
      );
      expect(await repo.excuse(id, date), isNotNull);
      await db.customStatement('DROP TRIGGER fail_delete');
      final beforeOperations = await db.select(db.syncOutbox).get();
      await repo.applyCommittedConstantDeletion(id);
      expect(await repo.constant(id), isNull);
      expect(await repo.record(fixture().criteriaVersions.first, date), isNull);
      expect(await repo.excuse(id, date), isNull);
      expect(await repo.transitions(id), isEmpty);
      expect(await repo.constant(otherId), isNotNull);
      expect(await db.select(db.syncTombstones).get(), hasLength(3));
      expect(await db.select(db.syncOutbox).get(), beforeOperations);
    },
  );
  test('excuse removal rolls back when outbox insert fails', () async {
    final db = await LocalDatabase.open(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = DailyConstantsRepository(db);
    final service = DailyConstantsService(
      repo,
      TestClock(now + Duration.millisecondsPerDay),
    );
    await repo.insertConstant(fixture(), LocalOperation('parent'));
    await service.saveExcuse(
      operationId: 'excuse',
      id: id,
      date: date,
      reason: 'test',
    );
    await db.customStatement(
      "CREATE TEMP TRIGGER fail_outbox BEFORE INSERT ON sync_outbox BEGIN SELECT RAISE(ABORT, 'test'); END",
    );
    await expectLater(
      service.removeExcuse(operationId: 'remove-excuse', id: id, date: date),
      throwsA(StorageFailure.write),
    );
    expect(await repo.excuse(id, date), isNotNull);
    await db.customStatement('DROP TRIGGER fail_outbox');
    await service.removeExcuse(
      operationId: 'remove-excuse',
      id: id,
      date: date,
    );
    expect(await repo.excuse(id, date), isNull);
  });
  test('clock contradiction preserves history, correction resumes and removal is atomic', () async {
    final db = await LocalDatabase.open(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = DailyConstantsRepository(db);
    final clock = TestClock(now + Duration.millisecondsPerDay);
    final service = DailyConstantsService(repo, clock);
    await repo.insertConstant(fixture(), LocalOperation('parent'));
    await service.setDailyValue(
      operationId: 'save',
      id: id,
      date: date,
      value: 3,
      unit: 'صفحة',
    );
    clock.instant = midnight - 1;
    expect(
      (await repo.record(fixture().criteriaVersions.first, date))!.numericValue,
      3,
    );
    expect(
      (await repo.refreshSchedule(clock)).schedules[id]!
          .resolveDay(date)
          .isClosed,
      isTrue,
    );
    await expectLater(
      service.setDailyValue(
        operationId: 'fix',
        id: id,
        date: date,
        value: 4,
        unit: 'صفحة',
      ),
      throwsA(ChangeFailure.untrustedTime),
    );
    clock.instant = now + Duration.millisecondsPerDay;
    await service.setDailyValue(
      operationId: 'fix',
      id: id,
      date: date,
      value: 4,
      unit: 'صفحة',
    );
    await service.removeDailyRecord(operationId: 'remove', id: id, date: date);
    await service.removeDailyRecord(operationId: 'remove', id: id, date: date);
    expect(await repo.record(fixture().criteriaVersions.first, date), isNull);
    final operations = await db.select(db.syncOutbox).get();
    expect(
      operations.where((o) => o.operationId == 'remove').single.operationType,
      'delete',
    );
  });
  test(
    'closed day accepts a correction while preserving its closure',
    () async {
      final db = await LocalDatabase.open(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = DailyConstantsRepository(db);
      final clock = TestClock(now + Duration.millisecondsPerDay);
      final service = DailyConstantsService(repo, clock);
      await repo.insertConstant(fixture(), LocalOperation('parent'));
      await service.setDailyValue(
        operationId: 'correction',
        id: id,
        date: date,
        value: 3,
        unit: 'صفحة',
      );
      expect(
        (await repo.record(
          fixture().criteriaVersions.first,
          date,
        ))!.numericValue,
        3,
      );
      expect(
        (await repo.refreshSchedule(clock)).schedules[id]!
            .resolveDay(date)
            .isClosed,
        isTrue,
      );
    },
  );
  test(
    'pause preserves today, retry is idempotent and archive blocks pause',
    () async {
      final db = await LocalDatabase.open(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = DailyConstantsRepository(db);
      final clock = TestClock(now);
      final service = DailyConstantsService(repo, clock);
      await repo.insertConstant(fixture(), LocalOperation('parent'));
      Future<void> pause() => service.changeLifecycle(
        operationId: 'pause',
        id: id,
        target: LifecycleState.paused,
      );
      await pause();
      await pause();
      expect(await repo.transitions(id), hasLength(1));
      final snapshot = await repo.refreshSchedule(clock);
      expect(
        snapshot.schedules[id]!.resolveDay(date).structurallyEligible,
        isTrue,
      );
      await service.changeLifecycle(
        operationId: 'archive',
        id: id,
        target: LifecycleState.archived,
      );
      await expectLater(
        service.changeLifecycle(
          operationId: 'invalid',
          id: id,
          target: LifecycleState.paused,
        ),
        throwsA(ChangeFailure.invalidInput),
      );
      expect(await repo.transitions(id), hasLength(2));
    },
  );
}
