import 'dart:io';

import 'package:app/core/database/local_database.dart';
import 'package:drift/native.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

void main() {
  late File file;
  setUp(() async {
    final directory = await Directory.systemTemp.createTemp('imp03-open-');
    file = File('${directory.path}/fixture.sqlite');
    addTearDown(() => directory.delete(recursive: true));
  });

  test(
    'failed first commit rolls back every table and user_version, then retries',
    () async {
      var attempts = 0;
      final executor = NativeDatabase(
        file,
        setup: (raw) {
          raw.commitFilter = () {
            attempts++;
            return false;
          };
        },
      );
      await expectLater(
        LocalDatabase.open(executor),
        throwsA(StorageFailure.open),
      );
      expect(attempts, greaterThan(0));
      final raw = sqlite3.open(file.path);
      expect(raw.userVersion, 0);
      expect(raw.select('SELECT name FROM sqlite_schema'), isEmpty);
      raw.close();
      final db = await LocalDatabase.open(NativeDatabase(file));
      addTearDown(db.close);
      expect(
        (await db.customSelect('PRAGMA user_version').getSingle())
            .data
            .values
            .single,
        1,
      );
    },
  );

  for (final version in [0, 1, 2]) {
    test(
      'reject unrecognized schema $version without reset or downgrade',
      () async {
        final raw = sqlite3.open(file.path);
        raw.execute('CREATE TABLE fixture (id TEXT PRIMARY KEY, value TEXT)');
        raw.execute(
          "INSERT INTO fixture VALUES ('original', 'بيانات اصطناعية')",
        );
        raw.userVersion = version;
        raw.close();
        for (var i = 0; i < 2; i++) {
          await expectLater(
            LocalDatabase.open(NativeDatabase(file)),
            throwsA(StorageFailure.unsupportedSchema),
          );
        }
        final check = sqlite3.open(file.path);
        addTearDown(check.close);
        expect(check.userVersion, version);
        expect(
          check
              .select("SELECT value FROM fixture WHERE id='original'")
              .single['value'],
          'بيانات اصطناعية',
        );
        expect(
          check.select("SELECT name FROM sqlite_schema WHERE type='table'"),
          hasLength(1),
        );
      },
    );
  }

  test('unreadable content remains byte-for-byte intact', () async {
    final bytes = List.generate(512, (i) => i % 256);
    await file.writeAsBytes(bytes);
    await expectLater(
      LocalDatabase.open(NativeDatabase(file)),
      throwsA(StorageFailure.open),
    );
    expect(await file.readAsBytes(), bytes);
  });

  test('background connection opens and reopens the same schema', () async {
    for (var i = 0; i < 2; i++) {
      final db = await LocalDatabase.open(
        NativeDatabase.createInBackground(file),
      );
      expect(
        (await db.customSelect('PRAGMA foreign_keys').getSingle())
            .data
            .values
            .single,
        1,
      );
      await db.close();
    }
  });

  test(
    'same-version file missing a required ownership constraint is rejected',
    () async {
      final db = await LocalDatabase.open(NativeDatabase(file));
      await db.close();
      final raw = sqlite3.open(file.path);
      final sql =
          raw
                  .select(
                    "SELECT sql FROM sqlite_schema WHERE name='daily_excuses'",
                  )
                  .single['sql']
              as String;
      raw.execute('DROP TABLE daily_excuses');
      raw.execute(
        sql.replaceFirst(
          RegExp(r'REFERENCES [^,]+ON DELETE CASCADE', caseSensitive: false),
          '',
        ),
      );
      expect(raw.select('PRAGMA foreign_key_list(daily_excuses)'), isEmpty);
      raw.close();
      await expectLater(
        LocalDatabase.open(NativeDatabase(file)),
        throwsA(StorageFailure.unsupportedSchema),
      );
    },
  );
}
