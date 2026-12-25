import 'dart:convert';

import 'package:app/core/database/local_database.dart';
import 'package:app/core/database/local_outbox.dart';
import 'package:app/core/time/mod_recurrence.dart';
import 'package:app/features/auth/services/device_init_service.dart';
import 'package:app/features/daily_constants/models/mod_constant_change.dart';
import 'package:app/features/daily_constants/models/mod_measurement.dart';
import 'package:app/features/daily_constants/repositories/daily_constants_repository.dart';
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
}
