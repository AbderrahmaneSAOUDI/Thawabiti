import 'dart:io';

import 'package:app/core/database/local_database.dart';
import 'package:app/core/database/local_outbox.dart';
import 'package:app/core/time/logical_calendar.dart';
import 'package:app/features/auth/models/mod_owner_binding.dart';
import 'package:app/features/auth/services/device_init_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../daily_constants/repositories/fixtures.dart';

void main() {
  test('gate remains uninitialized without approval or binding', () async {
    final db = await LocalDatabase.open(NativeDatabase.memory());
    final service = DeviceInitService(db);
    expect(
      await service.checkGate(approvedOwnerUid: null, clock: TestClock(now)),
      DeviceInitStatus.uninitialized,
    );
    expect(
      await service.checkGate(
        approvedOwnerUid: 'synthetic-owner',
        clock: TestClock(now),
      ),
      DeviceInitStatus.uninitialized,
    );
    await db.close();
  });

  test('bindAndInitialize persists across reopen, redacts UID and shares outbox keys', () async {
    final dir = Directory.systemTemp.createTempSync('device_init_');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/data.sqlite');
    var db = await LocalDatabase.open(NativeDatabase(file));
    var service = DeviceInitService(db);
    final binding = await service.bindAndInitialize(
      approvedOwnerUid: 'synthetic-owner-secret',
      generation: 'gen-1',
      initialRevision: 7,
      clock: TestClock(now),
    );
    expect(binding.toString(), isNot(contains('synthetic-owner-secret')));
    final outbox = LocalOutbox(db);
    await outbox.commit(
      operation: LocalOperation('op-1'),
      entity: 'daily_constants',
      key: id,
      action: 'create',
      payload: const {'ok': true},
      createdAt: now,
      write: () async {},
    );
    final op = (await db.select(db.syncOutbox).get()).single;
    expect(op.deviceId, binding.deviceId);
    expect(op.dataGeneration, 'gen-1');
    await db.close();

    db = await LocalDatabase.open(NativeDatabase(file));
    service = DeviceInitService(db);
    expect(
      await service.checkGate(
        approvedOwnerUid: 'synthetic-owner-secret',
        clock: TestClock(now),
      ),
      DeviceInitStatus.ready,
    );
    expect(
      await service.checkGate(
        approvedOwnerUid: 'different-owner',
        clock: TestClock(now),
      ),
      DeviceInitStatus.ownerMismatch,
    );
    await expectLater(
      service.bindAndInitialize(
        approvedOwnerUid: 'different-owner',
        generation: 'gen-2',
        initialRevision: 8,
        clock: TestClock(now),
      ),
      throwsA(BindingFailure.ownerMismatch),
    );
    await db.close();
  });

  test('clock contradiction blocks ready gate and initialization', () async {
    final db = await LocalDatabase.open(NativeDatabase.memory());
    final service = DeviceInitService(db);
    await db
        .into(db.timeCheckpoint)
        .insert(
          CheckpointRow(
            id: 1,
            acceptedThrough: LogicalCalendar.dayStart('2026-12-25'),
          ),
        );
    await expectLater(
      service.bindAndInitialize(
        approvedOwnerUid: 'synthetic-owner',
        generation: 'gen-1',
        initialRevision: 0,
        clock: TestClock(now),
      ),
      throwsA(BindingFailure.untrustedTime),
    );
    expect(
      await service.checkGate(
        approvedOwnerUid: 'synthetic-owner',
        clock: TestClock(now),
      ),
      DeviceInitStatus.uninitialized,
    );
    final futureNow = LogicalCalendar.dayStart('2026-12-25');
    await service.bindAndInitialize(
      approvedOwnerUid: 'synthetic-owner',
      generation: 'gen-1',
      initialRevision: 0,
      clock: TestClock(futureNow),
    );
    expect(
      await service.checkGate(
        approvedOwnerUid: 'synthetic-owner',
        clock: TestClock(now),
      ),
      DeviceInitStatus.clockContradiction,
    );
    await db.close();
  });
}
