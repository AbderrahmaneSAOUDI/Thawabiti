import 'dart:io';

import 'package:app/core/database/local_database.dart';
import 'package:app/core/time/mod_recurrence.dart';
import 'package:app/features/daily_constants/models/mod_constant_change.dart';
import 'package:app/features/daily_constants/models/mod_measurement.dart';
import 'package:app/features/daily_constants/repositories/daily_constants_repository.dart';
import 'package:app/features/daily_constants/services/daily_constants_service.dart';
import 'package:drift/native.dart';
import 'package:test/test.dart';

import '../repositories/fixtures.dart';

Future<void> checkManagementReopen(Directory sandbox) async {
  final file = File('${sandbox.path}/criteria.sqlite');
  Future<LocalDatabase> open() =>
      LocalDatabase.open(NativeDatabase.createInBackground(file));
  final clock = TestClock(now);
  const initial = Criteria(Measurement.boolean(), Recurrence.daily());
  const next = Criteria(Measurement.abstinence(), Recurrence.daily());
  const create = CreateConstant('create', 'تجربة', initial);
  final original = await open();
  late ChangeReceipt result;
  late List<OperationRow> operations;
  try {
    final service = DailyConstantsService(
      DailyConstantsRepository(original),
      clock,
    );
    result = await service.createConstant(create);
    final key = result.id;
    final first = (await service.constant(key))!;
    expect(first.initialBefore(now)!.effectiveAt, result.effectiveAt);
    expect(first.effectiveAt(now), isNull);
    expect(first.futureAt(now), isNull);
    await service.updateInitialCriteria(
      UpdateInitial(
        'configure',
        key,
        criteria: Criteria(
          const Measurement.boolean(),
          Recurrence.specificDays(1),
        ),
      ),
    );
    await service.updateDetails(UpdateDetails('rename', key, name: 'تعديل'));
    clock.instant = result.effectiveAt!;
    final second = await service.scheduleCriteriaChange(
      ScheduleCriteria('second', key, next),
    );
    clock.instant++;
    final edited = await service.editCriteriaChange(
      EditFuture('edit', key, 2, initial),
    );
    expect(edited.effectiveAt, second.effectiveAt);
    final pending = (await service.constant(key))!.futureAt(clock.instant)!;
    expect(pending.createdAt, second.savedAt);
    expect(pending.updatedAt, edited.savedAt);
    expect(pending.measurement.type, MeasurementType.boolean);
    final cancel = CancelCriteria('cancel', key, 2);
    final preview = await service.preview(cancel);
    clock.instant += 5000;
    final receipt = await service.cancelCriteriaChange(
      cancel,
      confirmed: preview,
    );
    expect(receipt, (
      id: key,
      version: 2,
      savedAt: clock.instant,
      effectiveAt: null,
    ));
    expect(
      await service.cancelCriteriaChange(cancel, confirmed: preview),
      receipt,
    );
    expect((await service.constant(key))!.lastVersionNo, 2);
    final third = await service.scheduleCriteriaChange(
      ScheduleCriteria('third', key, next),
    );
    expect(third.version, 3);
    operations = await original.select(original.syncOutbox).get();
    expect(
      operations.where((o) => o.entityKey == key).map((o) => o.operationId),
      unorderedEquals([
        'create',
        'configure',
        'rename',
        'second',
        'edit',
        'cancel',
        'third',
      ]),
    );
    expect(
      operations.singleWhere((o) => o.operationId == 'third').dependencies,
      '["cancel"]',
    );
    clock.instant = third.effectiveAt! + 1;
  } finally {
    await original.close();
  }
  final reopened = await open();
  try {
    final service = DailyConstantsService(
      DailyConstantsRepository(reopened),
      clock,
    );
    final value = (await service.constants()).single;
    expect(value.id, result.id);
    expect(value.name, 'تعديل');
    expect(value.criteriaVersions.map((v) => v.versionNo), [1, 3]);
    expect(value.criteriaVersions.first.recurrence.weekdaysMask, 1);
    expect(value.effectiveAt(clock.instant)!.versionNo, 3);
    expect(await service.createConstant(create), result);
    expect(
      (await service.scheduleCriteriaChange(
        ScheduleCriteria('second', result.id, next),
      )).version,
      2,
    );
    expect(
      (await service.cancelCriteriaChange(
        CancelCriteria('cancel', result.id, 2),
      )).version,
      2,
    );
    expect(
      (await service.constant(result.id))!.criteriaVersions
          .map((v) => v.versionNo),
      [1, 3],
    );
    expect(
      await reopened.select(reopened.syncOutbox).get(),
      unorderedEquals(operations),
    );
  } finally {
    await reopened.close();
  }
}
