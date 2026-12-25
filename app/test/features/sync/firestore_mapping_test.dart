import 'dart:convert';

import 'package:app/core/database/local_database.dart';
import 'package:app/core/database/local_outbox.dart';
import 'package:app/core/time/mod_recurrence.dart';
import 'package:app/features/auth/services/device_init_service.dart';
import 'package:app/features/daily_constants/models/mod_constant_change.dart';
import 'package:app/features/daily_constants/models/mod_measurement.dart';
import 'package:app/features/daily_constants/repositories/daily_constants_repository.dart';
import 'package:app/features/daily_constants/repositories/fact_mapping.dart';
import 'package:app/features/sync/models/mod_sync.dart';
import 'package:app/features/sync/repositories/firestore_cloud_repository.dart';
import 'package:app/features/sync/repositories/sync_store.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../daily_constants/repositories/fixtures.dart';

void main() {
  test('canonical Firestore and tombstone IDs separate constant and versioned keys', () {
    expect(canonicalFirestoreDocId('daily_constants', id), id);
    expect(canonicalFirestoreDocId('time_checkpoint', '1'), '1');
    expect(
      canonicalFirestoreDocId('daily_records', jsonEncode([id, date])),
      '${id}__$date',
    );
    expect(
      canonicalFirestoreDocId('criteria_versions', jsonEncode([id, 2])),
      '${id}__2',
    );
    expect(
      canonicalTombstoneDocId(
        entityType: 'daily_constants',
        entityKey: id,
        deletionRevision: 7,
      ),
      'daily_constants__$id',
    );
    expect(
      canonicalTombstoneDocId(
        entityType: 'daily_records',
        entityKey: jsonEncode([id, date]),
        deletionRevision: 7,
      ),
      'daily_records__${id}__${date}__7',
    );
    expect(
      canonicalTombstoneDocId(
        entityType: 'daily_records',
        entityKey: jsonEncode([id, date]),
        deletionRevision: 9,
      ),
      'daily_records__${id}__${date}__9',
    );
    expect(
      canonicalTombstoneDocId(
        entityType: 'criteria_versions',
        entityKey: jsonEncode([id, 2]),
        deletionRevision: 10,
      ),
      'criteria_versions__${id}__2__10',
    );
    expect(firestoreCollectionFor('daily_constants'), 'constants');
    expect(firestoreCollectionFor('criteria_versions'), 'criteria_versions');
  });

  test('SyncStore applies repeated same-day delete and standalone criteria_versions cancel', () async {
    final db = await LocalDatabase.open(NativeDatabase.memory());
    final repo = DailyConstantsRepository(db);
    await DeviceInitService(db).bindAndInitialize(
      approvedOwnerUid: 'synthetic-owner',
      generation: 'gen-1',
      initialRevision: 0,
      clock: TestClock(now),
    );
    await repo.insertConstant(fixture(), LocalOperation('seed'));
    await repo.applyChange(
      ScheduleCriteria(
        'sched-v2',
        id,
        const Criteria(Measurement.boolean(), Recurrence.daily()),
      ),
      TestClock(now),
    );
    expect((await repo.constant(id))!.criteriaVersions, hasLength(2));

    final store = SyncStore(db, repo);
    // Standalone v2 cancellation tombstone in Firestore key format (`cid__2`).
    await store.applySafeRemoteChange(
      generation: 'gen-1',
      now: now,
      change: CloudChange(
        revision: 3,
        entityType: 'criteria_versions',
        entityKey: '${id}__2',
        operationId: 'cancel-v2',
        operationType: 'cancel',
        tombstone: CloudTombstone(
          entityType: 'criteria_versions',
          entityKey: '${id}__2',
          deletionRevision: 3,
          operationId: 'cancel-v2',
          deletedAt: now,
          dataGeneration: 'gen-1',
        ),
      ),
    );
    expect(
      (await repo.constant(id))!.criteriaVersions.map((v) => v.versionNo),
      [1],
    );

    // Repeated same-day record delete using Firestore key format (`cid__date`).
    final recData = <String, Object?>{
      'constant_id': id,
      'logical_date': date,
      'measurement_type': 'count',
      'actual_value': 4,
      'occurred_at': null,
      'violation_recorded': null,
      'abstinence_confirmed_at': null,
      'recorded_at': now,
      'updated_at': now,
    };
    await store.applySafeRemoteChange(
      generation: 'gen-1',
      now: now,
      change: CloudChange(
        revision: 4,
        entityType: 'daily_records',
        entityKey: '${id}__$date',
        operationId: 'put-1',
        operationType: 'put',
        data: {'record': recData},
      ),
    );
    expect(await db.select(db.dailyRecords).get(), hasLength(1));

    for (final rev in [5, 7]) {
      await store.applySafeRemoteChange(
        generation: 'gen-1',
        now: now,
        change: CloudChange(
          revision: rev,
          entityType: 'daily_records',
          entityKey: '${id}__$date',
          operationId: 'del-$rev',
          operationType: 'delete',
          tombstone: CloudTombstone(
            entityType: 'daily_records',
            entityKey: '${id}__$date',
            deletionRevision: rev,
            operationId: 'del-$rev',
            deletedAt: now,
            dataGeneration: 'gen-1',
          ),
        ),
      );
      expect(await db.select(db.dailyRecords).get(), isEmpty);
      if (rev == 5) {
        await store.applySafeRemoteChange(
          generation: 'gen-1',
          now: now,
          change: CloudChange(
            revision: 6,
            entityType: 'daily_records',
            entityKey: '${id}__$date',
            operationId: 'put-2',
            operationType: 'put',
            data: {
              'record': {...recData, 'actual_value': 6},
            },
          ),
        );
        expect(await db.select(db.dailyRecords).get(), hasLength(1));
      }
    }
    expect(
      (await db.select(db.syncTombstones).get())
          .where((t) => t.entityType == 'daily_records')
          .single
          .deletionRevision,
      7,
    );
    await db.close();
  });

  test('localEntityKeyFromFirestore and extractFirestoreEntityBody match TRSP v1', () {
    expect(localEntityKeyFromFirestore('daily_constants', id), id);
    expect(localEntityKeyFromFirestore('time_checkpoint', '1'), '1');
    expect(
      localEntityKeyFromFirestore('daily_records', '${id}__$date'),
      jsonEncode([id, date]),
    );
    expect(
      localEntityKeyFromFirestore('daily_excuses', '${id}__$date'),
      jsonEncode([id, date]),
    );
    expect(
      localEntityKeyFromFirestore('criteria_versions', '${id}__2'),
      jsonEncode([id, 2]),
    );
    expect(
      localEntityKeyFromFirestore('lifecycle_transitions', '${id}__4'),
      jsonEncode([id, 4]),
    );

    final recordBody = extractFirestoreEntityBody(
      'daily_records',
      {
        'recordingRequestV1': '["req"]',
        'fact': {'constant_id': id, 'actual_value': 2},
      },
      'op-rec',
      5,
    );
    expect(recordBody.containsKey('recordingRequestV1'), isFalse);
    expect(recordBody.containsKey('fact'), isFalse);
    expect(recordBody['actual_value'], 2);
    expect(recordBody['last_operation_id'], 'op-rec');
    expect(recordBody['entity_revision'], 5);

    final excuseBody = extractFirestoreEntityBody(
      'daily_excuses',
      {
        'recordingRequestV1': '["req"]',
        'fact': {'constant_id': id, 'reason': 'sick'},
      },
      'op-exc',
      6,
    );
    expect(excuseBody.containsKey('recordingRequestV1'), isFalse);
    expect(excuseBody['reason'], 'sick');
    expect(excuseBody['entity_revision'], 6);
  });

  test('markConfirmed advances dependent baseRevision and resolution keeps order', () async {
    final db = await LocalDatabase.open(NativeDatabase.memory());
    final repo = DailyConstantsRepository(db);
    await DeviceInitService(db).bindAndInitialize(
      approvedOwnerUid: 'synthetic-owner',
      generation: 'gen-1',
      initialRevision: 0,
      clock: TestClock(now),
    );
    final store = SyncStore(db, repo);
    await repo.insertConstant(fixture(), LocalOperation('op-1'));
    await repo.applyChange(
      UpdateDetails('op-2', id, name: 'Renamed'),
      TestClock(now),
    );
    await repo.applyChange(
      ScheduleCriteria(
        'op-3',
        id,
        const Criteria(Measurement.boolean(), Recurrence.daily()),
      ),
      TestClock(now),
    );
    await store.markConfirmed(
      CloudOperationReceipt(
        operationId: 'op-1',
        dataGeneration: 'gen-1',
        cloudRevision: 2,
        entityType: 'daily_constants',
        entityKey: id,
        deviceId: 'dev-1',
        operationType: 'create',
        createdAt: now,
      ),
    );
    await store.markConfirmed(
      CloudOperationReceipt(
        operationId: 'op-2',
        dataGeneration: 'gen-1',
        cloudRevision: 7,
        entityType: 'daily_constants',
        entityKey: id,
        deviceId: 'dev-1',
        operationType: 'details',
        createdAt: now,
      ),
    );
    final op3 = (await store.outboxOrdered()).singleWhere(
      (o) => o.operationId == 'op-3',
    );
    expect(op3.operationId, 'op-3');
    expect(op3.baseRevision, 7);

    final originalSeq = op3.localSequence;
    await store.replaceWithConflictResolution(
      resolvedOperationId: 'op-3',
      newOperationId: 'op-3-resolved',
      latestKnownRevision: 7,
      newPayload: const {'ok': true},
      now: now,
    );
    final resolved = (await store.outboxOrdered()).singleWhere(
      (o) => o.operationId == 'op-3-resolved',
    );
    expect(resolved.operationId, 'op-3-resolved');
    expect(resolved.localSequence, originalSeq);
    expect(resolved.baseRevision, 7);
    await db.close();
  });

  test('applySafeRemoteChange never regresses daily_constants.lastVersionNo', () async {
    final db = await LocalDatabase.open(NativeDatabase.memory());
    final repo = DailyConstantsRepository(db);
    await DeviceInitService(db).bindAndInitialize(
      approvedOwnerUid: 'synthetic-owner',
      generation: 'gen-1',
      initialRevision: 0,
      clock: TestClock(now),
    );
    await repo.insertConstant(fixture(), LocalOperation('seed'));
    await repo.applyChange(
      ScheduleCriteria(
        'sched-v2',
        id,
        const Criteria(Measurement.boolean(), Recurrence.daily()),
      ),
      TestClock(now),
    );
    final staleRemote = (await db.select(db.dailyConstants).getSingle())
        .copyWith(lastVersionNo: 1, name: 'Remote Details')
        .toJson();
    await SyncStore(db, repo).applySafeRemoteChange(
      generation: 'gen-1',
      now: now,
      change: CloudChange(
        revision: 7,
        entityType: 'daily_constants',
        entityKey: id,
        operationId: 'remote-det',
        operationType: 'details',
        data: {'constant': staleRemote},
      ),
    );
    final merged = await repo.constant(id);
    expect(merged, isNotNull);
    expect(merged!.name, 'Remote Details');
    expect(merged.lastVersionNo, 2);
    expect(merged.criteriaVersions.map((v) => v.versionNo), [1, 2]);
    await db.close();
  });

  test('applySafeRemoteChange imports criteriaList on new device constant create', () async {
    final db = await LocalDatabase.open(NativeDatabase.memory());
    final repo = DailyConstantsRepository(db);
    await DeviceInitService(db).bindAndInitialize(
      approvedOwnerUid: 'synthetic-owner',
      generation: 'gen-1',
      initialRevision: 0,
      clock: TestClock(now),
    );
    final seeded = fixture();
    final cJson = constantRow(seeded).toJson();
    final v1Json = criteriaRow(seeded.criteriaVersions.single).toJson();
    await SyncStore(db, repo).applySafeRemoteChange(
      generation: 'gen-1',
      now: now,
      change: CloudChange(
        revision: 2,
        entityType: 'daily_constants',
        entityKey: id,
        operationId: 'remote-create',
        operationType: 'create',
        data: {
          'constant': cJson,
          'criteriaList': [v1Json],
        },
      ),
    );
    final pulled = await repo.constant(id);
    expect(pulled, isNotNull);
    expect(pulled!.lastVersionNo, 1);
    expect(pulled.criteriaVersions.map((v) => v.versionNo), [1]);
    await db.close();
  });
}
