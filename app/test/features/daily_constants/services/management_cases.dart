import 'dart:io';

import 'package:app/core/database/local_database.dart';
import 'package:app/core/database/local_outbox.dart';
import 'package:app/core/time/mod_recurrence.dart';
import 'package:app/features/daily_constants/models/domain_validation.dart';
import 'package:app/features/daily_constants/models/mod_constant_change.dart';
import 'package:app/features/daily_constants/models/mod_daily_excuse.dart';
import 'package:app/features/daily_constants/models/mod_lifecycle_transition.dart';
import 'package:app/features/daily_constants/models/mod_measurement.dart';
import 'package:app/features/daily_constants/repositories/daily_constants_repository.dart';
import 'package:app/features/daily_constants/services/daily_constants_service.dart';
import 'package:app/features/daily_constants/repositories/repository_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/native.dart';
import 'package:test/test.dart';

import '../repositories/fixtures.dart';
import 'reopen_scenario.dart';

void memoryCases() {
  late LocalDatabase db;
  late DailyConstantsRepository repo;
  late DailyConstantsService service;
  late TestClock clock;
  var reject = false;
  const simple = Criteria(Measurement.boolean(), Recurrence.daily());
  const changed = Criteria(Measurement.abstinence(), Recurrence.daily());
  const create = CreateConstant(
    'create',
    'ثابت',
    simple,
    description: 'وصف',
    colorKey: 'red',
    iconKey: 'book',
  );
  setUp(() async {
    reject = false;
    db = await LocalDatabase.open(
      NativeDatabase.memory(
        setup: (raw) {
          raw.commitFilter = () => !reject;
        },
      ),
    );
    addTearDown(db.close);
    repo = DailyConstantsRepository(db);
    clock = TestClock(now);
    service = DailyConstantsService(repo, clock);
  });
  Future<List<OperationRow>> operations() => db.select(db.syncOutbox).get();
  Future<void> fail(
    String table, {
    String when = '',
    String action = 'INSERT',
  }) => db.customStatement(
    "CREATE TEMP TRIGGER interrupt BEFORE $action ON $table $when BEGIN SELECT RAISE(ABORT,'private'); END",
  );
  test('Riverpod shares the overridden repository and clock', () async {
    final scope = ProviderContainer(
      overrides: [
        repositoryProvider.overrideWith((ref) async => repo),
        clockProvider.overrideWithValue(clock),
      ],
    );
    addTearDown(scope.dispose);
    final api = (await scope.read(dailyConstantsServiceProvider.future))!;
    final key = (await api.createConstant(create)).id;
    expect((await repo.constant(key))!.createdAt, now);
    expect(clock.readings, 1);
  });
  test(
    'day rollover invalidates preview without advancing checkpoint on failure',
    () async {
      const today = CreateConstant('t', 'اسم', simple, start: Start.today());
      final preview = await service.preview(today);
      clock.instant = midnight + 86400000;
      await expectLater(
        service.createConstant(today, confirmed: preview),
        throwsA(ChangeFailure.stalePreview),
      );
      expect(await repo.checkpoint(), isNull);
      expect(await operations(), isEmpty);
    },
  );
  test(
    'same criteria and stale changes do not write or consume numbers',
    () async {
      await repo.insertConstant(fixture(), LocalOperation('legacy'));
      final identical = Criteria(
        Measurement.count(NumericComparison.atLeast, 1, unit: 'صفحة'),
        const Recurrence.daily(),
      );
      await expectLater(
        service.scheduleCriteriaChange(ScheduleCriteria('same', id, identical)),
        throwsA(ChangeFailure.unchanged),
      );
      expect(await operations(), hasLength(1));
      final receipt = await service.scheduleCriteriaChange(
        const ScheduleCriteria('s', id, simple),
      );
      expect(receipt.version, 2);
      final before = await operations();
      await expectLater(
        service.editCriteriaChange(
          const EditFuture('sameFuture', id, 2, simple),
        ),
        throwsA(ChangeFailure.unchanged),
      );
      expect(await operations(), before);
    },
  );
  test(
    'AC02 six measurements times three patterns with independent UUIDs',
    () async {
      final keys = <String>{};
      for (final m in [
        const Measurement.boolean(),
        Measurement.count(NumericComparison.atMost, 0, unit: 'صفحات'),
        Measurement.duration(NumericComparison.exactly, 0),
        Measurement.quantity(
          NumericComparison.atLeast,
          maxSafeInteger,
          unit: 'مل',
        ),
        Measurement.time(TimeComparison.at, 0),
        const Measurement.abstinence(),
      ]) {
        for (final r in [
          const Recurrence.daily(),
          Recurrence.specificDays(127),
          Recurrence.weeklyQuota(7),
        ]) {
          final criteria = Criteria(m, r);
          final result = await service.createConstant(
            CreateConstant('op${keys.length}', 'مكرر', criteria),
          );
          checkConstantId(result.id);
          keys.add(result.id);
          final value = (await service.constant(result.id))!;
          expect(value.activationAt, midnight + 86400000);
          expect(value.lastVersionNo, 1);
          expect(
            Criteria.from(value.criteriaVersions.single).sameAs(criteria),
            isTrue,
          );
        }
      }
      expect(keys, hasLength(18));
      expect(await service.constants(), hasLength(18));
      expect(await db.select(db.dailyRecords).get(), isEmpty);
      expect(await db.select(db.dailyExcuses).get(), isEmpty);
      expect(await db.select(db.lifecycleTransitions).get(), isEmpty);
    },
  );
  test('today requires fresh confirmation and uses save time even with no opportunity', () async {
    final req = CreateConstant(
      'today',
      'تجربة',
      Criteria(
        Measurement.time(TimeComparison.at, 0),
        const Recurrence.daily(),
      ),
      start: const Start.today(),
    );
    final preview = await service.preview(req);
    expect(await operations(), isEmpty);
    await expectLater(
      service.createConstant(req),
      throwsA(ChangeFailure.confirmationRequired),
    );
    clock.instant = midnight + 60000;
    await expectLater(
      service.createConstant(req, confirmed: preview),
      throwsA(ChangeFailure.stalePreview),
    );
    final updated = await service.preview(req);
    expect(updated.lacksTimeOpportunity, isTrue);
    clock.instant++;
    final saved = await service.createConstant(req, confirmed: updated);
    expect(saved.effectiveAt, clock.instant);
    expect((await service.constant(saved.id))!.activationAt, clock.instant);
    expect(await db.select(db.dailyRecords).get(), isEmpty);
  });
  for (final state in LifecycleState.values) {
    test(
      'details and initial changes respect activation in ${state.name}',
      () async {
        final key = (await service.createConstant(create)).id;
        if (state != LifecycleState.active) {
          await repo.insertTransition(
            LifecycleTransition(
              constantId: key,
              transitionNo: 1,
              targetState: state,
              occurredAt: now,
            ),
            LocalOperation('transition'),
          );
        }
        clock.instant++;
        final details = UpdateDetails(
          'change',
          key,
          description: const Field(null),
          colorKey: const Field('blue'),
          iconKey: const Field(null),
        );
        await service.updateDetails(details);
        final v = (await service.constant(key))!;
        expect(
          [
            v.description,
            v.iconKey,
            v.colorKey,
            v.name,
            v.createdAt,
            v.activationAt,
          ],
          [null, null, 'blue', 'ثابت', now, midnight + 86400000],
        );
        expect(v.criteriaVersions.single.updatedAt, now);
        final initial = UpdateInitial(
          'start',
          key,
          start: const Start.on('2026-12-23'),
          criteria: Criteria(
            const Measurement.abstinence(),
            Recurrence.weeklyQuota(3),
          ),
        );
        final initialPreview = await service.preview(initial);
        clock.instant++;
        final moved = await service.updateActivation(
          initial,
          confirmed: initialPreview,
        );
        final value = (await service.constant(key))!;
        expect(value.criteriaVersions.single.effectiveAt, value.activationAt);
        expect(value.criteriaVersions.single.recurrence.weeklyQuota, 3);
        expect(value.criteriaVersions.single.createdAt, now);
        clock.instant = moved.effectiveAt! - 1;
        final stale = UpdateInitial('stale', key, criteria: simple);
        final preview = await service.preview(stale);
        clock.instant++;
        await expectLater(
          service.updateInitialCriteria(stale, confirmed: preview),
          throwsA(ChangeFailure.alreadyActive),
        );
        clock.instant++;
        await expectLater(
          service.updateActivation(
            UpdateInitial('late', key, start: const Start.tomorrow()),
          ),
          throwsA(ChangeFailure.alreadyActive),
        );
        await service.updateDetails(UpdateDetails('rename', key, name: 'جديد'));
        await service.updateDetails(details);
        expect((await service.constant(key))!.name, 'جديد');
        expect(
          (await repo.transitions(key)).length,
          state == LifecycleState.active ? 0 : 1,
        );
        expect(
          (await service.scheduleCriteriaChange(
            ScheduleCriteria('new', key, simple),
          )).effectiveAt,
          midnight + 7 * 86400000,
        );
      },
    );
  }
  test('same millisecond criteria change invalidates today preview', () async {
    final key = (await service.createConstant(create)).id;
    final req = UpdateInitial('today', key, start: const Start.today());
    final preview = await service.preview(req);
    await service.updateInitialCriteria(
      UpdateInitial('edit', key, criteria: changed),
    );
    await expectLater(
      service.updateActivation(req, confirmed: preview),
      throwsA(ChangeFailure.stalePreview),
    );
    final confirmed = await service.preview(req);
    clock.instant++;
    expect(
      (await service.updateActivation(req, confirmed: confirmed)).effectiveAt,
      clock.instant,
    );
  });
  test('concurrent retries use one reading, one future, immutable status and payload', () async {
    final pair = await Future.wait([
      service.createConstant(create),
      service.createConstant(create),
    ]);
    expect(pair.first, pair.last);
    expect(clock.readings, 1);
    final key = pair.first.id;
    clock.instant = pair.first.effectiveAt!;
    final req = ScheduleCriteria('sched', key, changed);
    final results = await Future.wait([
      service.scheduleCriteriaChange(req),
      service.scheduleCriteriaChange(req),
    ]);
    expect(results.first, results.last);
    expect(clock.readings, 2);
    await expectLater(
      service.scheduleCriteriaChange(ScheduleCriteria('another', key, changed)),
      throwsA(ChangeFailure.pendingExists),
    );
    await expectLater(
      service.createConstant(const CreateConstant('create', 'آخر', simple)),
      throwsA(StorageFailure.operationMismatch),
    );
    await expectLater(
      service.scheduleCriteriaChange(ScheduleCriteria('sched', key, simple)),
      throwsA(StorageFailure.operationMismatch),
    );
    for (final status in ['Pending', 'Sending', 'Retry', 'Conflict']) {
      await db.customStatement(
        "UPDATE sync_outbox SET status=?, attempt_count=3 WHERE operation_id='sched'",
        [status],
      );
      final snapshot = await operations();
      clock.instant += 86400000;
      expect(await service.scheduleCriteriaChange(req), results.first);
      expect(await operations(), snapshot);
    }
    expect(clock.readings, 3);
  });
  test('two distinct concurrent operations cannot both schedule', () async {
    await repo.insertConstant(fixture(), LocalOperation('legacy'));
    Future<Object> attempt(String op) async {
      try {
        return await service.scheduleCriteriaChange(
          ScheduleCriteria(op, id, simple),
        );
      } on ChangeFailure catch (e) {
        return e;
      }
    }

    final outcomes = await Future.wait([attempt('a'), attempt('b')]);
    expect(outcomes.whereType<ChangeReceipt>(), hasLength(1));
    expect(outcomes, contains(ChangeFailure.pendingExists));
    expect((await service.constant(id))!.lastVersionNo, 2);
  });
  test('historical IMP-03 facts and adjacent parent survive edits and cancellation', () async {
    final parent = fixture(history: true);
    await repo.insertConstant(parent, LocalOperation('legacy'));
    await repo.insertConstant(fixture(key: otherId), LocalOperation('other'));
    await repo.putRecord(total(parent, 7), LocalOperation('record'));
    await repo.putExcuse(
      DailyExcuse(
        constantId: id,
        logicalDate: date,
        recordedAt: now,
        updatedAt: now,
      ),
      LocalOperation('excuse'),
    );
    await repo.insertTransition(
      LifecycleTransition(
        constantId: id,
        transitionNo: 1,
        targetState: LifecycleState.archived,
        occurredAt: now,
      ),
      LocalOperation('archive'),
    );
    final old = await operations();
    final previous = await db.select(db.criteriaVersions).get();
    final other = (await db.select(db.dailyConstants).get()).singleWhere(
      (r) => r.id == otherId,
    );
    clock.instant += 3 * 86400000;
    await expectLater(
      service.updateDetails(const UpdateDetails('legacy', id, name: 'x')),
      throwsA(StorageFailure.operationMismatch),
    );
    await service.updateDetails(
      const UpdateDetails('rename', id, name: 'عربي'),
    );
    await service.scheduleCriteriaChange(
      const ScheduleCriteria('schedule', id, simple),
    );
    for (final n in [1, 3, 4]) {
      await expectLater(
        service.cancelCriteriaChange(CancelCriteria('bad', id, n)),
        throwsA(ChangeFailure.wrongVersion),
      );
      await expectLater(
        service.editCriteriaChange(EditFuture('badEdit', id, n, changed)),
        throwsA(ChangeFailure.wrongVersion),
      );
    }
    await service.editCriteriaChange(const EditFuture('edit', id, 5, changed));
    await service.cancelCriteriaChange(const CancelCriteria('cancel', id, 5));
    expect(
      await db.select(db.criteriaVersions).get(),
      unorderedEquals(previous),
    );
    expect(await db.select(db.dailyConstants).get(), contains(other));
    expect(
      (await repo.record(parent.criteriaVersions.first, date))!.numericValue,
      7,
    );
    expect((await repo.excuse(id, date))!.recordedAt, now);
    expect(
      (await repo.transitions(id)).single.targetState,
      LifecycleState.archived,
    );
    expect(await operations(), containsAll(old));
  });
  test(
    'confirmed cancellation after 1ms cannot be redirected to a replacement',
    () async {
      await repo.insertConstant(fixture(), LocalOperation('legacy'));
      await service.scheduleCriteriaChange(
        const ScheduleCriteria('schedule', id, simple),
      );
      const cancel = CancelCriteria('cancel', id, 2);
      final preview = await service.preview(cancel);
      clock.instant++;
      final receipt = await service.cancelCriteriaChange(
        cancel,
        confirmed: preview,
      );
      expect(receipt.savedAt, clock.instant);
      expect(receipt.effectiveAt, isNull);
      expect((await service.constant(id))!.lastVersionNo, 2);
      final replacement = await service.scheduleCriteriaChange(
        const ScheduleCriteria('replacement', id, simple),
      );
      expect(replacement.version, 3);
      final snapshot = await operations();
      await expectLater(
        service.cancelCriteriaChange(
          const CancelCriteria('other', id, 3),
          confirmed: preview,
        ),
        throwsA(ChangeFailure.stalePreview),
      );
      await expectLater(
        service.cancelCriteriaChange(
          const CancelCriteria('other', id, 2),
          confirmed: preview,
        ),
        throwsA(ChangeFailure.wrongVersion),
      );
      expect(
        await service.cancelCriteriaChange(cancel, confirmed: preview),
        receipt,
      );
      expect(
        (await service.constant(id))!.futureAt(clock.instant)!.versionNo,
        3,
      );
      expect(await operations(), snapshot);
    },
  );
  test('changing only the future boundary invalidates cancellation', () async {
    await repo.insertConstant(fixture(history: true), LocalOperation('legacy'));
    const cancel = CancelCriteria('cancel', id, 3);
    final preview = await service.preview(cancel);
    // Simulate a changed snapshot with identical criteria and timestamps.
    await db.customStatement(
      'UPDATE criteria_versions SET effective_at = effective_at + 86400000 WHERE version_no = 3',
    );
    await expectLater(
      service.cancelCriteriaChange(cancel, confirmed: preview),
      throwsA(ChangeFailure.stalePreview),
    );
    expect(await operations(), hasLength(1));
  });
  test('same millisecond edit requires a new cancellation preview', () async {
    await repo.insertConstant(fixture(), LocalOperation('legacy'));
    await service.scheduleCriteriaChange(
      const ScheduleCriteria('schedule', id, simple),
    );
    const cancel = CancelCriteria('cancel', id, 2);
    final preview = await service.preview(cancel);
    await service.editCriteriaChange(const EditFuture('edit', id, 2, changed));
    final snapshot = await operations();
    await expectLater(
      service.cancelCriteriaChange(cancel, confirmed: preview),
      throwsA(ChangeFailure.stalePreview),
    );
    expect(await operations(), snapshot);
    final fresh = await service.preview(cancel);
    expect(Criteria.from(fresh.pending!).sameAs(changed), isTrue);
    await service.cancelCriteriaChange(cancel, confirmed: fresh);
  });
  test('editing and cancelling close exactly at effect, checkpoint blocks rollback', () async {
    await repo.insertConstant(fixture(), LocalOperation('legacy'));
    final result = await service.scheduleCriteriaChange(
      const ScheduleCriteria('schedule', id, simple),
    );
    clock.instant = result.effectiveAt! - 1;
    const edit = EditFuture('edit', id, 2, changed);
    const cancel = CancelCriteria('cancel', id, 2);
    final preview = await service.preview(edit);
    final cancellation = await service.preview(cancel);
    clock.instant++;
    await expectLater(
      service.editCriteriaChange(edit, confirmed: preview),
      throwsA(ChangeFailure.wrongVersion),
    );
    await expectLater(
      service.cancelCriteriaChange(cancel, confirmed: cancellation),
      throwsA(ChangeFailure.wrongVersion),
    );
    clock.instant++;
    await expectLater(
      service.cancelCriteriaChange(cancel, confirmed: cancellation),
      throwsA(ChangeFailure.wrongVersion),
    );
    clock.instant--;
    await repo.observe(clock);
    clock.instant--;
    await expectLater(
      service.cancelCriteriaChange(cancel, confirmed: cancellation),
      throwsA(ChangeFailure.untrustedTime),
    );
    await expectLater(
      service.updateDetails(const UpdateDetails('rename', id, name: 'x')),
      throwsA(ChangeFailure.untrustedTime),
    );
    expect((await repo.checkpoint())!.acceptedThrough, result.effectiveAt);
    expect((await service.constant(id))!.lastVersionNo, 2);
  });
  for (final failure in [
    'daily_constants',
    'criteria_versions',
    'sync_outbox',
    'commit',
  ]) {
    test(
      'rollback including checkpoint and metadata on $failure failure',
      () async {
        if (failure == 'commit') {
          reject = true;
        } else {
          await fail(
            failure,
            when: failure == 'sync_outbox'
                ? "WHEN NEW.operation_id='create'"
                : '',
          );
        }
        await expectLater(
          service.createConstant(create),
          throwsA(StorageFailure.write),
        );
        reject = false;
        for (final table in db.allTables) {
          expect(await db.select(table).get(), isEmpty);
        }
      },
    );
  }
  test(
    'atomic activation, ordinal increment and cancellation rollback',
    () async {
      final key = (await service.createConstant(create)).id;
      await fail('criteria_versions', action: 'UPDATE');
      await expectLater(
        service.updateActivation(
          UpdateInitial('move', key, start: const Start.on('2026-12-25')),
        ),
        throwsA(StorageFailure.write),
      );
      expect((await service.constant(key))!.activationAt, midnight + 86400000);
      await db.customStatement('DROP TRIGGER interrupt');
      clock.instant = midnight + 86400000;
      final schedule = ScheduleCriteria('schedule', key, changed);
      await fail('criteria_versions');
      await expectLater(
        service.scheduleCriteriaChange(schedule),
        throwsA(StorageFailure.write),
      );
      expect((await service.constant(key))!.lastVersionNo, 1);
      await db.customStatement('DROP TRIGGER interrupt');
      await service.scheduleCriteriaChange(schedule);
      final before = await operations();
      final cancel = CancelCriteria('cancel', key, 2);
      final preview = await service.preview(cancel);
      final parents = await db.select(db.dailyConstants).get();
      final versions = await db.select(db.criteriaVersions).get();
      final checkpoint = (await repo.checkpoint())!.acceptedThrough;
      clock.instant++;
      await fail('sync_outbox', when: "WHEN NEW.operation_id='cancel'");
      await expectLater(
        service.cancelCriteriaChange(cancel, confirmed: preview),
        throwsA(StorageFailure.write),
      );
      expect(await db.select(db.dailyConstants).get(), parents);
      expect(await db.select(db.criteriaVersions).get(), versions);
      expect((await repo.checkpoint())!.acceptedThrough, checkpoint);
      expect(await operations(), before);
    },
  );
}

void main() {
  test(
    'file history and receipts survive cancellation, replacement and reopen',
    () async {
      final dir = await Directory.systemTemp.createTemp('criteria-');
      addTearDown(() => dir.delete(recursive: true));
      await checkManagementReopen(dir);
    },
  );
  group('memory', memoryCases);
}
