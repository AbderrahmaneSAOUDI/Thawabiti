import 'package:app/core/database/local_database.dart';
import 'package:drift/native.dart';
import 'package:test/test.dart';

void main() {
  late LocalDatabase db;
  setUp(() async {
    db = await LocalDatabase.open(NativeDatabase.memory());
    addTearDown(db.close);
  });

  test(
    'schema 1 has exactly nine strict tables, FK enforcement and FULL sync',
    () async {
      for (final entry in {
        'user_version': 1,
        'foreign_keys': 1,
        'synchronous': 2,
      }.entries) {
        expect(
          (await db.customSelect('PRAGMA ${entry.key}').getSingle())
              .data
              .values
              .single,
          entry.value,
        );
      }
      final rows = await db
          .customSelect(
            "SELECT name, strict FROM pragma_table_list WHERE name NOT GLOB 'sqlite_*'",
          )
          .get();
      expect(
        rows.map((r) => r.read<String>('name')),
        unorderedEquals([
          'daily_constants',
          'criteria_versions',
          'daily_records',
          'daily_excuses',
          'lifecycle_transitions',
          'time_checkpoint',
          'sync_outbox',
          'sync_metadata',
          'sync_tombstones',
        ]),
      );
      expect(rows.every((r) => r.read<int>('strict') == 1), isTrue);
    },
  );

  test(
    'column types, nullability and ordered primary keys match SDD-02',
    () async {
      // Prefix * marks primary-key columns, suffix ? nullable columns.
      const shapes = {
        'daily_constants': '*id name description? color_key? icon_key? activation_at last_version_no created_at updated_at',
        'criteria_versions': '*constant_id *version_no measurement_type comparison_type? target_value? target_minute? unit? recurrence_type weekdays_mask? weekly_quota? effective_at created_at updated_at',
        'daily_records': '*constant_id *logical_date measurement_type actual_value? occurred_at? violation_recorded? abstinence_confirmed_at? recorded_at updated_at',
        'daily_excuses':
            '*constant_id *logical_date reason? recorded_at updated_at',
        'lifecycle_transitions':
            '*constant_id *transition_no target_state occurred_at reason?',
        'time_checkpoint': '*id accepted_through',
        'sync_outbox': '*operation_id device_id entity_type entity_key operation_type base_revision? payload local_sequence created_at attempt_count status last_error? data_generation? dependencies conflict_data?',
        'sync_metadata':
            '*metadata_key remote_revision? metadata_value? updated_at',
        'sync_tombstones': '*entity_type *entity_key deletion_revision operation_id deleted_at *data_generation',
      };
      const integers = {
        'last_version_no',
        'version_no',
        'target_value',
        'target_minute',
        'weekdays_mask',
        'weekly_quota',
        'actual_value',
        'violation_recorded',
        'transition_no',
        'accepted_through',
        'local_sequence',
        'attempt_count',
      };
      for (final entry in shapes.entries) {
        final rows = await db
            .customSelect('PRAGMA table_info(${entry.key})')
            .get();
        final expected = entry.value.split(' ');
        expect(rows, hasLength(expected.length));
        var pk = 0;
        for (final (i, row) in rows.indexed) {
          final name = row.read<String>('name');
          expect(name, expected[i].replaceAll(RegExp('[*?]'), ''));
          expect(row.read<int>('notnull'), expected[i].endsWith('?') ? 0 : 1);
          expect(row.read<int>('pk'), expected[i].startsWith('*') ? ++pk : 0);
          final integer =
              integers.contains(name) ||
              name.endsWith('_at') ||
              name.endsWith('_revision') ||
              entry.key == 'time_checkpoint';
          expect(
            row.read<String>('type'),
            integer ? 'INTEGER' : 'TEXT',
            reason: name,
          );
        }
      }
    },
  );

  test(
    'exclusive ownership only, unique effective time and lifecycle order',
    () async {
      const children = {
        'criteria_versions',
        'daily_records',
        'daily_excuses',
        'lifecycle_transitions',
      };
      for (final table in db.allTables) {
        final fks = await db
            .customSelect('PRAGMA foreign_key_list(${table.actualTableName})')
            .get();
        if (children.contains(table.actualTableName)) {
          expect(fks.single.data, containsPair('table', 'daily_constants'));
          expect(fks.single.data, containsPair('from', 'constant_id'));
          expect(fks.single.data, containsPair('to', 'id'));
          expect(fks.single.data, containsPair('on_delete', 'CASCADE'));
        } else {
          expect(fks, isEmpty);
        }
      }
      final index = await db
          .customSelect('PRAGMA index_info(lifecycle_by_time)')
          .get();
      expect(index.map((r) => r.read<String>('name')), [
        'constant_id',
        'occurred_at',
        'transition_no',
      ]);
    },
  );

  test('checkpoint is a singleton at logical midnight', () async {
    for (final invalid in ['2, -3600000', '1, 0', 'NULL, -3600000']) {
      await expectLater(
        db.customStatement('INSERT INTO time_checkpoint VALUES ($invalid)'),
        throwsA(isA<SqliteException>()),
      );
    }
    await db.customStatement(
      'INSERT INTO time_checkpoint VALUES (1, -3600000)',
    );
    await expectLater(
      db.customStatement(
        'UPDATE time_checkpoint SET accepted_through=-90000000',
      ),
      throwsA(isA<SqliteException>()),
    );
    await expectLater(
      db.customStatement('INSERT INTO time_checkpoint VALUES (1, 82800000)'),
      throwsA(isA<SqliteException>()),
    );
  });
}
