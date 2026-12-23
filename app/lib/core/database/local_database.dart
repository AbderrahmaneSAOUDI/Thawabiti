import 'package:drift/drift.dart';

part 'local_database.g.dart';

/// Public failures carry no SQL, file paths, parameters or row contents.
enum StorageFailure implements Exception {
  open,
  unsupportedSchema,
  read,
  write,
  operationMismatch,
  close,
}

@DriftDatabase(include: {'tables/schema.drift'})
final class LocalDatabase extends _$LocalDatabase {
  LocalDatabase._(super.executor);

  @override
  int get schemaVersion => 1;

  static Future<LocalDatabase> open(QueryExecutor executor) async {
    final db = LocalDatabase._(executor);
    try {
      // Drift opens lazily. Do not expose a connection until migration and
      // validation have actually finished.
      await db.customSelect('SELECT 1').getSingle();
      return db;
    } catch (error) {
      await db.close();
      if (error is StorageFailure) rethrow;
      throw StorageFailure.open;
    }
  }

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) async {
      await _configure();
      await transaction(() async {
        final objects = await customSelect(
          "SELECT 1 FROM sqlite_schema WHERE name NOT GLOB 'sqlite_*' LIMIT 1",
        ).get();
        if (objects.isNotEmpty) throw StorageFailure.unsupportedSchema;
        await migrator.createAll();
        await _validateSchema();
        // Commit the version with the DDL, even if the process stops before
        // Drift's own post-migration assignment of the same version.
        await customStatement('PRAGMA user_version = $schemaVersion');
      });
    },
    onUpgrade: (_, from, to) async => throw StorageFailure.unsupportedSchema,
    beforeOpen: (details) async {
      if (!details.wasCreated) {
        await _configure();
        await _validateSchema();
      }
    },
  );

  Future<void> _configure() async {
    await customStatement('PRAGMA foreign_keys = ON');
    await customStatement('PRAGMA synchronous = FULL');
    final keys = await customSelect('PRAGMA foreign_keys').getSingle();
    if (keys.read<int>('foreign_keys') != 1) throw StorageFailure.open;
  }

  Future<void> _validateSchema() async {
    final rows = await customSelect('''
      SELECT t.name AS table_name, c.name AS column_name, c.type, c.pk, c."notnull"
      FROM pragma_table_list AS t JOIN pragma_table_info(t.name) AS c
      WHERE t.schema = 'main' AND t.type = 'table' AND t.strict = 1
    ''').get();
    final columns = {
      for (final row in rows)
        (row.read<String>('table_name'), row.read<String>('column_name')): (
          row.read<String>('type'),
          row.read<int>('pk') != 0,
          row.read<int>('notnull') != 0,
        ),
    };
    for (final table in allTables) {
      for (final column in table.$columns) {
        final expected = (
          column.type == DriftSqlType.int ? 'INTEGER' : 'TEXT',
          table.$primaryKey.contains(column),
          !column.$nullable,
        );
        if (columns.remove((table.actualTableName, column.$name)) != expected) {
          throw StorageFailure.unsupportedSchema;
        }
      }
    }
    final objects = await customSelect(
      "SELECT name FROM sqlite_schema WHERE name NOT GLOB 'sqlite_*'",
    ).get();
    final names = objects.map((row) => row.read<String>('name')).toSet();
    if (columns.isNotEmpty ||
        names.length != allSchemaEntities.length ||
        !names.containsAll(
          allSchemaEntities.map((entry) => entry.entityName),
        )) {
      throw StorageFailure.unsupportedSchema;
    }
    // foreign_key_check alone cannot detect a missing FK declaration.
    final links = await customSelect('''
      SELECT t.name, f."table", f."from", f."to", f.on_delete
      FROM sqlite_schema AS t JOIN pragma_foreign_key_list(t.name) AS f
      WHERE t.type = 'table'
    ''').get();
    final owners = {
      criteriaVersions.actualTableName,
      dailyRecords.actualTableName,
      dailyExcuses.actualTableName,
      lifecycleTransitions.actualTableName,
    };
    for (final link in links) {
      if (!owners.remove(link.read<String>('name')) ||
          link.data['table'] != dailyConstants.actualTableName ||
          link.data['from'] != 'constant_id' ||
          link.data['to'] != 'id' ||
          link.data['on_delete'] != 'CASCADE') {
        throw StorageFailure.unsupportedSchema;
      }
    }
    if (owners.isNotEmpty) throw StorageFailure.unsupportedSchema;
    if ((await customSelect('PRAGMA foreign_key_check').get()).isNotEmpty) {
      throw StorageFailure.open;
    }
  }

  @override
  Future<void> close() async {
    try {
      await super.close();
    } catch (_) {
      throw StorageFailure.close;
    }
  }
}
