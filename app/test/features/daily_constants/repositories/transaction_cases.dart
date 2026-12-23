import 'package:app/core/database/local_database.dart';
import 'package:app/core/database/local_outbox.dart';
import 'package:app/features/daily_constants/models/mod_daily_excuse.dart';
import 'package:app/features/daily_constants/repositories/daily_constants_repository.dart';
import 'package:drift/native.dart';
import 'package:test/test.dart';

import 'fixtures.dart';

void main() {
  late LocalDatabase db;
  late DailyConstantsRepository repo;
  final parent = fixture(history: true);
  var rejectCommit = false;
  setUp(() async {
    rejectCommit = false;
    db = await LocalDatabase.open(
      NativeDatabase.memory(
        setup: (raw) {
          raw.commitFilter = () => !rejectCommit;
        },
      ),
    );
    addTearDown(db.close);
    repo = DailyConstantsRepository(db);
  });

  Future<void> failBefore(String table, {String when = ''}) => db
      .customStatement('''CREATE TEMP TRIGGER interrupt BEFORE INSERT ON $table
      $when BEGIN SELECT RAISE(ABORT, 'synthetic private error'); END''');

  for (final table in ['criteria_versions', 'sync_metadata', 'sync_outbox']) {
    test(
      'AC17: failure in $table rolls back parent, history, sequence and operation',
      () async {
        await failBefore(
          table,
          when: switch (table) {
            'criteria_versions' => 'WHEN NEW.version_no=3',
            'sync_metadata' => "WHEN NEW.metadata_key='local_sequence'",
            _ => '',
          },
        );
        final request = LocalOperation('create');
        await expectLater(
          repo.insertConstant(parent, request),
          throwsA(StorageFailure.write),
        );
        for (final table in db.allTables) {
          expect(await db.select(table).get(), isEmpty);
        }
        await db.customStatement('DROP TRIGGER interrupt');
        await repo.insertConstant(parent, request);
        expect((await repo.constant(id))!.criteriaVersions, hasLength(2));
        expect((await db.select(db.syncOutbox).getSingle()).localSequence, 1);
      },
    );
  }

  test('orphan fact fails without side effects and can be retried', () async {
    final request = LocalOperation('write');
    await expectLater(
      repo.putRecord(total(parent, 1), request),
      throwsA(StorageFailure.write),
    );
    expect(await db.select(db.syncOutbox).get(), isEmpty);
    await repo.insertConstant(parent, LocalOperation('create'));
    await repo.putRecord(total(parent, 1), request);
    expect(await db.select(db.syncOutbox).get(), hasLength(2));
  });

  test(
    'outbox failure restores previous total, sequence and unrelated parent',
    () async {
      await repo.insertConstant(parent, LocalOperation('create'));
      await repo.insertConstant(fixture(key: otherId), LocalOperation('other'));
      await repo.putRecord(total(parent, 1), LocalOperation('first'));
      await failBefore('sync_outbox');
      await expectLater(
        repo.putRecord(total(parent, 9), LocalOperation('edit')),
        throwsA(StorageFailure.write),
      );
      expect(
        (await repo.record(parent.criteriaVersions.first, date))!.numericValue,
        1,
      );
      expect(await repo.constant(otherId), isNotNull);
      await db.customStatement('DROP TRIGGER interrupt');
      await repo.putRecord(total(parent, 9), LocalOperation('edit'));
      final rows = await db.select(db.syncOutbox).get();
      expect(
        rows.map((row) => row.localSequence),
        unorderedEquals([1, 2, 3, 4]),
      );
      expect(await db.select(db.dailyRecords).get(), hasLength(1));
    },
  );

  test(
    'same ID replays once, preserves newer state and rejects changed meaning',
    () async {
      final request = LocalOperation('r', dependencies: ['create']);
      await repo.insertConstant(parent, LocalOperation('create'));
      await Future.wait(
        List.generate(5, (_) => repo.putRecord(total(parent, 1), request)),
      );
      await repo.putRecord(total(parent, 2), LocalOperation('new'));
      await repo.putRecord(total(parent, 1), request);
      expect(
        (await repo.record(parent.criteriaVersions.first, date))!.numericValue,
        2,
      );
      await expectLater(
        repo.putRecord(total(parent, 3), request),
        throwsA(StorageFailure.operationMismatch),
      );
      await expectLater(
        repo.putRecord(total(parent, 1), LocalOperation('r')),
        throwsA(StorageFailure.operationMismatch),
      );
      await expectLater(
        repo.insertConstant(parent, request),
        throwsA(StorageFailure.operationMismatch),
      );
      expect(await db.select(db.syncOutbox).get(), hasLength(3));
      await expectLater(
        db.customStatement(
          "INSERT INTO sync_outbox SELECT * FROM sync_outbox WHERE operation_id='r'",
        ),
        throwsA(isA<SqliteException>()),
      );
    },
  );

  test(
    'concurrent requests serialize by submission, independent of clock',
    () async {
      await repo.insertConstant(parent, LocalOperation('create'));
      await Future.wait([
        for (var i = 0; i < 20; i++)
          repo.putRecord(
            total(parent, i, updatedAt: now - i),
            LocalOperation('op$i'),
          ),
      ]);
      final rows = await db
          .customSelect(
            'SELECT operation_id,local_sequence FROM sync_outbox ORDER BY local_sequence',
          )
          .get();
      expect(
        rows.map((r) => r.read<int>('local_sequence')),
        List.generate(21, (i) => i + 1),
      );
      expect(
        rows.skip(1).map((r) => r.read<String>('operation_id')),
        List.generate(20, (i) => 'op$i'),
      );
      expect(
        (await repo.record(parent.criteriaVersions.first, date))!.numericValue,
        19,
      );
    },
  );

  test(
    'explicit null clears optional content without removing the record',
    () async {
      await repo.insertConstant(parent, LocalOperation('create'));
      await repo.putRecord(total(parent, 0), LocalOperation('zero'));
      for (final reason in ['سبب', null]) {
        await repo.putExcuse(
          DailyExcuse(
            constantId: id,
            logicalDate: date,
            reason: reason,
            recordedAt: now,
            updatedAt: now,
          ),
          LocalOperation('excuse-$reason'),
        );
        expect((await repo.excuse(id, date))!.reason, reason);
      }
      expect(
        (await repo.record(parent.criteriaVersions.first, date))!.numericValue,
        0,
      );
    },
  );

  test('AC13: no publication on checkpoint or outbox failure', () async {
    final clock = TestClock(now);
    await failBefore('time_checkpoint');
    await expectLater(repo.observe(clock), throwsA(StorageFailure.write));
    expect(await repo.checkpoint(), isNull);
    await db.customStatement('DROP TRIGGER interrupt');
    expect((await repo.observe(clock)).checkpoint.acceptedThrough, midnight);
    await failBefore('sync_outbox');
    clock.instant += Duration.millisecondsPerDay;
    await expectLater(repo.observe(clock), throwsA(StorageFailure.write));
    expect((await repo.checkpoint())!.acceptedThrough, midnight);
    expect(await db.select(db.syncOutbox).get(), hasLength(1));
    expect(clock.readings, 3);
  });

  test('AC13: aborted outer commit cannot publish a new closure', () async {
    rejectCommit = true;
    await expectLater(
      repo.observe(TestClock(now)),
      throwsA(StorageFailure.write),
    );
    rejectCommit = false;
    expect(await repo.checkpoint(), isNull);
    expect(await db.select(db.syncOutbox).get(), isEmpty);
    expect(
      (await repo.observe(TestClock(now))).checkpoint.acceptedThrough,
      midnight,
    );
  });
}
