import 'dart:io';

// IMP05-R01: Always run on physical Android via:
//   python3 scripts/run_android_integration.py -d <DEVICE_ID>
// This uses --flavor integration (com.saoudi.thawabiti.integration) so the
// personal app (com.saoudi.thawabiti) and its local database are never removed.

import 'package:app/core/database/local_database.dart';
import 'package:app/core/database/local_outbox.dart';
import 'package:app/core/time/logical_calendar.dart';
import 'package:app/core/time/mod_recurrence.dart';
import 'package:app/features/daily_constants/models/mod_measurement.dart';
import 'package:app/features/daily_constants/models/mod_constant_change.dart';
import 'package:app/features/daily_constants/models/domain_validation.dart';
import 'package:app/features/daily_constants/models/mod_daily_record.dart';
import 'package:app/features/daily_constants/models/recording_request.dart';
import 'package:app/features/daily_constants/services/daily_constants_service.dart';
import 'package:app/features/daily_constants/repositories/daily_constants_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';

import '../test/features/daily_constants/repositories/fixtures.dart';

import '../test/features/daily_constants/services/reopen_scenario.dart';
import '../test/features/daily_constants/services/schedule_reopen_scenario.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Android: IMP-06 synthetic recording survives reopen and retry', (
    _,
  ) async {
    final support = await getApplicationSupportDirectory();
    final sandbox = await support.createTemp('recording-acceptance-');
    addTearDown(() => sandbox.delete(recursive: true));
    final file = File('${sandbox.path}/synthetic.sqlite');
    Future<LocalDatabase> open() =>
        LocalDatabase.open(NativeDatabase.createInBackground(file));
    var database = await open();
    var repository = DailyConstantsRepository(database);
    final clock = TestClock(now);
    var service = DailyConstantsService(repository, clock);
    await repository.insertConstant(fixture(), LocalOperation('parent'));
    await repository.insertConstant(
      fixture(
        key: otherId,
        measure: Measurement.duration(NumericComparison.atLeast, 1),
        recurrence: Recurrence.weeklyQuota(1),
      ),
      LocalOperation('duration-parent'),
    );
    const quantityId = '00000000-0000-4000-8000-000000000003';
    await repository.insertConstant(
      fixture(
        key: quantityId,
        measure: Measurement.quantity(NumericComparison.atLeast, 1, unit: 'mL'),
      ),
      LocalOperation('quantity-parent'),
    );
    const quantity = RecordingRequest(
      operationId: 'quantity',
      constantId: quantityId,
      date: date,
      action: RecordingAction.adjustValue,
      value: '0.5',
      unit: 'L',
    );
    await service.record(quantity);
    await service.record(quantity);
    await expectLater(
      service.setDailyValue(
        operationId: 'invalid-quantity',
        id: quantityId,
        date: date,
        value: '0.0001',
        unit: 'L',
      ),
      throwsA(ChangeFailure.invalidInput),
    );
    await service.setDailyValue(
      operationId: 'duration',
      id: otherId,
      date: date,
      value: '1.5',
      unit: 'h',
    );
    expect(
      await service.evaluateWeek(otherId, LogicalCalendar.addDays(date, 7)),
      isNull,
    );

    const request = RecordingRequest(
      operationId: 'entry',
      constantId: id,
      date: date,
      action: RecordingAction.adjustValue,
      value: 2,
      unit: 'صفحة',
    );
    await service.record(request);
    await database.close();
    database = await open();
    addTearDown(database.close);
    repository = DailyConstantsRepository(database);
    service = DailyConstantsService(repository, clock);
    await service.record(request);
    final quantityParent = (await repository.constant(quantityId))!;
    expect(
      (await repository.record(
        quantityParent.criteriaVersions.single,
        date,
      ))!.numericValue,
      500,
    );
    await service.record(quantity);
    expect(
      (await database.select(database.syncOutbox).get()).where(
        (row) => row.operationId == 'quantity',
      ),
      hasLength(1),
    );
    final durationParent = (await repository.constant(otherId))!;
    expect(
      (await repository.record(
        durationParent.criteriaVersions.single,
        date,
      ))!.numericValue,
      5400000,
    );
    final parent = (await repository.constant(id))!;
    expect(
      (await repository.record(
        parent.criteriaVersions.single,
        date,
      ))!.numericValue,
      2,
    );
    expect(
      (await service.evaluateDay(id, date)).status,
      ObligationStatus.completed,
    );
    expect(
      (await database.select(database.syncOutbox).get()).where(
        (row) => row.operationId == 'entry',
      ),
      hasLength(1),
    );
  });

  testWidgets('Android: IMP-05 synthetic schedule and eligibility reopen', (
    _,
  ) async {
    final support = await getApplicationSupportDirectory();
    final sandbox = await support.createTemp('schedule-acceptance-');
    addTearDown(() => sandbox.delete(recursive: true));
    await checkScheduleReopen(sandbox);
  });

  testWidgets('Android: IMP-04 synthetic criteria and durable retries', (
    _,
  ) async {
    final support = await getApplicationSupportDirectory();
    final sandbox = await support.createTemp('criteria-acceptance-');
    addTearDown(() => sandbox.delete(recursive: true));
    await checkManagementReopen(sandbox);
  });

  testWidgets(
    'Android: reopen a separate synthetic file and its pending operation',
    (_) async {
      // Never start the application or open its production file.
      final support = await getApplicationSupportDirectory();
      final folder = await Directory('${support.path}/local_store')
          .create(recursive: true);
      final sandbox = await folder.createTemp('acceptance-');
      addTearDown(() => sandbox.delete(recursive: true));
      final file = File('${sandbox.path}/synthetic.sqlite');
      Future<LocalDatabase> open() =>
          LocalDatabase.open(NativeDatabase.createInBackground(file));
      final original = await open();
      try {
        final repository = DailyConstantsRepository(original);
        final parent = fixture();
        await repository.insertConstant(parent, LocalOperation('create'));
        await repository.putRecord(
          total(parent, maxSafeInteger),
          LocalOperation('save'),
        );
        await repository.observe(TestClock(now));
      } finally {
        await original.close();
      }
      final reopened = await open();
      addTearDown(reopened.close);
      final repository = DailyConstantsRepository(reopened);
      final parent = (await repository.constant(id))!;
      expect(parent.name, 'قراءة تجريبية');
      expect(
        (await repository.record(
          parent.criteriaVersions.single,
          date,
        ))!.numericValue,
        maxSafeInteger,
      );
      expect(
        (await repository.observe(TestClock(midnight - 1))).hasContradiction,
        isTrue,
      );
      final pending = await reopened.select(reopened.syncOutbox).get();
      expect(pending.map((op) => op.status), everyElement('Pending'));
      expect(pending, hasLength(3));
      expect(pending.map((op) => op.operationId), contains('save'));
    },
  );
}
