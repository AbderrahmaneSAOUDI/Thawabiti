import 'dart:convert';
import 'dart:io';

import 'package:app/core/database/local_database.dart';
import 'package:app/core/database/local_outbox.dart';
import 'package:app/features/daily_constants/models/domain_validation.dart';
import 'package:app/features/daily_constants/models/mod_daily_excuse.dart';
import 'package:app/features/daily_constants/models/mod_lifecycle_transition.dart';
import 'package:app/features/daily_constants/repositories/daily_constants_repository.dart';
import 'package:drift/native.dart';
import 'package:drift/isolate.dart';
import 'package:test/test.dart';

import 'fixtures.dart';

void main() {
  late LocalDatabase db;
  late DailyConstantsRepository repo;
  late File file;
  Future<void> open() async {
    db = await LocalDatabase.open(NativeDatabase.createInBackground(file));
    repo = DailyConstantsRepository(db);
  }

  Future<void> reopen() async {
    await db.close();
    await open();
  }

  setUp(() async {
    final dir = await Directory.systemTemp.createTemp('imp03-data-');
    file = File('${dir.path}/synthetic.sqlite');
    addTearDown(() => dir.delete(recursive: true));
    await open();
    addTearDown(() => db.close());
  });

  Future<void> populate(String key) async {
    final parent = fixture(key: key, history: true);
    await repo.insertConstant(parent, LocalOperation('parent-$key'));
    await repo.putRecord(
      total(parent, maxSafeInteger),
      LocalOperation('record-$key', dependencies: ['parent-$key']),
    );
    await repo.putExcuse(
      DailyExcuse(
        constantId: key,
        logicalDate: date,
        reason: 'عذر تجريبي',
        recordedAt: now,
        updatedAt: now + 1,
      ),
      LocalOperation('excuse-$key'),
    );
    await repo.insertTransition(
      LifecycleTransition(
        constantId: key,
        transitionNo: 1,
        targetState: LifecycleState.paused,
        occurredAt: now,
        reason: 'اختبار',
      ),
      LocalOperation('pause-$key'),
    );
  }

  Future<void> tombstone(String generation) async {
    await db
        .into(db.syncTombstones)
        .insert(
          TombstoneRow(
            entityType: 'daily_constants',
            entityKey: id,
            deletionRevision: 8,
            operationId: 'synthetic-$generation',
            deletedAt: now,
            dataGeneration: generation,
          ),
        );
  }

  test(
    'AC14/17: reopen all six facts and replay a pending operation once',
    () async {
      await populate(id);
      await repo.observe(TestClock(now));
      final before = await db.select(db.syncOutbox).get();
      expect(before, hasLength(5));
      expect(
        before.every(
          (o) =>
              o.status == 'Pending' &&
              o.baseRevision == null &&
              o.dataGeneration == null,
        ),
        isTrue,
      );
      expect(before.map((o) => o.deviceId).toSet(), hasLength(1));
      expect(before.first.deviceId, isNotEmpty);
      final metadata = await db.select(db.syncMetadata).get();
      expect(
        metadata.map((m) => m.metadataKey),
        unorderedEquals(['device_id', 'local_sequence']),
      );
      await reopen();
      final parent = (await repo.constant(id))!;
      expect(parent.id, id);
      expect(parent.name, 'قراءة تجريبية');
      expect(parent.description, 'مثال');
      expect(parent.iconKey, 'book');
      expect(parent.colorKey, isNull);
      expect(parent.lastVersionNo, 4);
      expect(parent.activationAt, midnight);
      expect(parent.createdAt, midnight - 1);
      expect(parent.updatedAt, now);
      expect(parent.criteriaVersions.map((c) => c.versionNo), [1, 3]);
      final actual = (await repo.record(parent.criteriaVersions.first, date))!;
      expect(actual.numericValue, maxSafeInteger);
      expect((await repo.excuse(id, date))!.reason, 'عذر تجريبي');
      final transition = (await repo.transitions(id)).single;
      expect(transition.constantId, id);
      expect(transition.transitionNo, 1);
      expect(transition.targetState, LifecycleState.paused);
      expect(transition.reason, 'اختبار');
      expect(transition.occurredAt, now);
      expect((await repo.checkpoint())!.acceptedThrough, midnight);
      await repo.putRecord(
        actual,
        LocalOperation('record-$id', dependencies: ['parent-$id']),
      );
      expect(await db.select(db.syncOutbox).get(), unorderedEquals(before));
      expect(await db.select(db.syncMetadata).get(), unorderedEquals(metadata));
      await repo.putRecord(total(parent, 0), LocalOperation('later'));
      final last = await (db.select(
        db.syncOutbox,
      )..where((o) => o.operationId.equals('later'))).getSingle();
      expect(last.deviceId, before.first.deviceId);
      expect(last.localSequence, 6);
    },
  );

  test('D02: cascade is confined to four owned tables', () async {
    await populate(id);
    await populate(otherId);
    await repo.observe(TestClock(now));
    await tombstone('g');
    final operations = await db.select(db.syncOutbox).get();
    final metadata = await db.select(db.syncMetadata).get();
    await db.customStatement('DELETE FROM daily_constants WHERE id=?', [id]);
    await reopen();
    expect(await repo.constant(id), isNull);
    expect(await repo.constant(otherId), isNotNull);
    for (final table in [
      'criteria_versions',
      'daily_records',
      'daily_excuses',
      'lifecycle_transitions',
    ]) {
      final rows = await db
          .customSelect('SELECT constant_id FROM $table')
          .get();
      expect(rows, hasLength(table == 'criteria_versions' ? 2 : 1));
      expect(
        rows.map((r) => r.read<String>('constant_id')),
        everyElement(otherId),
      );
    }
    expect((await repo.checkpoint())!.acceptedThrough, midnight);
    expect(await db.select(db.syncOutbox).get(), unorderedEquals(operations));
    expect(await db.select(db.syncMetadata).get(), unorderedEquals(metadata));
    expect((await db.select(db.syncTombstones).getSingle()).entityKey, id);
  });

  test(
    'AC13: first boundary, equal, jump and rollback survive reopening',
    () async {
      final clock = TestClock(now);
      expect(await repo.checkpoint(), isNull);
      final initial = await repo.observe(clock);
      expect(initial.checkpoint.acceptedThrough, midnight);
      expect(initial.checkpoint.isWeekClosed('2026-12-18'), isTrue);
      clock.instant = midnight;
      expect((await repo.observe(clock)).trustedNow, midnight);
      final next = midnight + 8 * Duration.millisecondsPerDay;
      clock.instant = next + 123;
      expect((await repo.observe(clock)).checkpoint.acceptedThrough, next);
      await reopen();
      clock.instant = next - 1;
      final rejected = await repo.observe(clock);
      expect(rejected.trustedNow, isNull);
      expect(rejected.hasContradiction, isTrue);
      expect(rejected.checkpoint.acceptedThrough, next);
      expect(clock.readings, 4);
      await reopen();
      expect((await repo.checkpoint())!.acceptedThrough, next);
      expect(await db.select(db.syncOutbox).get(), hasLength(2));
      expect(await db.select(db.dailyRecords).get(), isEmpty);
      expect(await db.select(db.dailyExcuses).get(), isEmpty);
    },
  );

  test('technical fixtures preserve generations, conflicts and uncertain operations without sending', () async {
    const generation = 'g2';
    final recordKey = jsonEncode([id, date]);
    final revisionKey = jsonEncode([
      'entity',
      generation,
      'daily_records',
      recordKey,
    ]);
    final references = {
      'owner_uid': 'synthetic-owner',
      'current_generation': generation,
      'last_pulled_revision': 23,
      revisionKey: {'actual_value': 0},
    };
    for (final entry in references.entries) {
      await db
          .into(db.syncMetadata)
          .insert(
            MetadataRow(
              metadataKey: entry.key,
              metadataValue: jsonEncode(entry.value),
              remoteRevision: entry.key == revisionKey ? 7 : null,
              updatedAt: now,
            ),
          );
    }
    await populate(id);
    await tombstone('g1');
    await tombstone('g2');
    await expectLater(
      tombstone('g2'),
      throwsA(
        isA<DriftRemoteException>().having(
          (e) => e.remoteCause.toString(),
          "SQLite failure",
          contains("constraint failed"),
        ),
      ),
    );
    final row = await (db.select(
      db.syncOutbox,
    )..where((o) => o.entityType.equals('daily_records'))).getSingle();
    expect(row.baseRevision, 7);
    expect(row.dataGeneration, generation);
    expect(jsonDecode(row.dependencies), ['parent-$id']);
    final conflict = jsonEncode({'remote': 0, 'local': maxSafeInteger});
    await db.customStatement(
      "UPDATE sync_outbox SET status='Sending',attempt_count=1 WHERE local_sequence=1",
    );
    await db.customStatement(
      "UPDATE sync_outbox SET status='Conflict',conflict_data=? WHERE local_sequence=2",
      [conflict],
    );
    await db.customStatement(
      "UPDATE sync_outbox SET status='Retry',last_error='offline' WHERE local_sequence=3",
    );
    await expectLater(
      db.customStatement("UPDATE sync_outbox SET status='unknown'"),
      throwsA(
        isA<DriftRemoteException>().having(
          (e) => e.remoteCause.toString(),
          "SQLite failure",
          contains("constraint failed"),
        ),
      ),
    );
    await reopen();
    await repo.insertConstant(
      fixture(history: true),
      LocalOperation('parent-$id'),
    );
    final ops = await db.select(db.syncOutbox).get();
    expect(
      ops.map((o) => o.status),
      unorderedEquals(['Sending', 'Conflict', 'Retry', 'Pending']),
    );
    expect(ops.singleWhere((o) => o.status == 'Sending').attemptCount, 1);
    expect(
      ops.singleWhere((o) => o.status == 'Conflict').conflictData,
      conflict,
    );
    expect(ops.singleWhere((o) => o.status == 'Retry').lastError, 'offline');
    final saved = await db.select(db.syncMetadata).get();
    for (final entry in references.entries) {
      expect(
        jsonDecode(
          saved.singleWhere((m) => m.metadataKey == entry.key).metadataValue!,
        ),
        entry.value,
      );
    }
    final tombstones = await db.select(db.syncTombstones).get();
    expect(
      tombstones.map((t) => t.dataGeneration),
      unorderedEquals(['g1', 'g2']),
    );
    expect(
      tombstones.every(
        (t) =>
            t.deletionRevision == 8 &&
            t.deletedAt == now &&
            t.operationId == 'synthetic-${t.dataGeneration}',
      ),
      isTrue,
    );
  });
}
