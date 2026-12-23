import 'dart:convert';

import 'package:app/core/database/local_database.dart' hide TimeCheckpoint;
import 'package:app/core/database/local_outbox.dart';
import 'package:app/core/time/clock.dart';
import 'package:app/core/time/logical_calendar.dart';
import 'package:app/core/time/mod_recurrence.dart';
import 'package:app/core/time/mod_time_checkpoint.dart';
import 'package:app/core/time/time_guard.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../models/mod_constant_change.dart';
import '../models/mod_criteria_version.dart';
import '../models/mod_daily_constant.dart';
import '../models/mod_daily_excuse.dart';
import '../models/mod_daily_record.dart';
import '../models/mod_lifecycle_transition.dart';
import '../models/mod_measurement.dart';
import '../models/domain_validation.dart';
import '../models/duration_conversion.dart';
import '../models/recording_request.dart';
import '../services/completion_evaluator.dart';
import '../services/weekly_quota_evaluator.dart';
import '../services/schedule_resolver.dart';
import '../services/statistics.dart';
import '../services/measurement_report.dart';
import 'fact_mapping.dart';
part 'constant_writes.dart';
part 'recording_writes.dart';
part 'lifecycle_writes.dart';
part 'statistics_reads.dart';

/// The application owns one database. All mutations pass through its
/// serialized transactions. No SQL, rows or raw exceptions reach the UI.
final class DailyConstantsRepository {
  DailyConstantsRepository(this._db) : _outbox = LocalOutbox(_db);
  final LocalDatabase _db;
  final LocalOutbox _outbox;

  Future<T> _guard<T>(StorageFailure failure, Future<T> Function() run) async {
    try {
      return await run();
    } on ChangeFailure {
      rethrow;
    } on StorageFailure {
      rethrow;
    } catch (_) {
      throw failure;
    }
  }

  /// Insert the complete history as one immutable snapshot. There is no
  /// upsert of the parent or deletion of cancelled/historical criteria.
  Future<void> insertConstant(DailyConstant value, LocalOperation operation) =>
      _guard(StorageFailure.write, () {
        final row = constantRow(value);
        final history = value.criteriaVersions.map(criteriaRow).toList();
        return _outbox.commit(
          operation: operation,
          entity: 'daily_constants',
          key: value.id,
          action: 'insert',
          createdAt: value.updatedAt,
          payload: {
            'constant': row.toJson(),
            'criteria': history.map((item) => item.toJson()).toList(),
          },
          write: () async {
            await _db.into(_db.dailyConstants).insert(row);
            for (final item in history) {
              await _db.into(_db.criteriaVersions).insert(item);
            }
          },
        );
      });

  Future<DailyConstant?> constant(String id) => _guard(
    StorageFailure.read,
    () => _db.transaction(() async {
      final row = await (_db.select(
        _db.dailyConstants,
      )..where((c) => c.id.equals(id))).getSingleOrNull();
      if (row == null) return null;
      final history =
          await (_db.select(_db.criteriaVersions)
                ..where((c) => c.constantId.equals(id))
                ..orderBy([(c) => OrderingTerm.asc(c.versionNo)]))
              .get();
      return constantFrom(row, history);
    }),
  );

  /// Persist a supplied total. This does not compute or adjust a measurement.
  Future<void> putRecord(DailyRecord value, LocalOperation operation) => _guard(
    StorageFailure.write,
    () {
      final row = recordRow(value);
      return _outbox.commit(
        operation: operation,
        entity: 'daily_records',
        key: jsonEncode([row.constantId, row.logicalDate]),
        action: 'put',
        createdAt: row.updatedAt,
        payload: row.toJson(),
        write: () async {
          await _db
              .into(_db.dailyRecords)
              .insert(row, onConflict: DoUpdate((_) => row.toCompanion(false)));
        },
      );
    },
  );

  Future<DailyRecord?> record(CriteriaVersion criteria, String date) =>
      _guard(StorageFailure.read, () async {
        final row =
            await (_db.select(_db.dailyRecords)..where(
                  (r) =>
                      r.constantId.equals(criteria.constantId) &
                      r.logicalDate.equals(date),
                ))
                .getSingleOrNull();
        return row == null ? null : recordFrom(row, criteria);
      });

  Future<void> putExcuse(DailyExcuse value, LocalOperation operation) => _guard(
    StorageFailure.write,
    () {
      final row = excuseRow(value);
      return _outbox.commit(
        operation: operation,
        entity: 'daily_excuses',
        key: jsonEncode([row.constantId, row.logicalDate]),
        action: 'put',
        createdAt: row.updatedAt,
        payload: row.toJson(),
        write: () async {
          await _db
              .into(_db.dailyExcuses)
              .insert(row, onConflict: DoUpdate((_) => row.toCompanion(false)));
        },
      );
    },
  );

  Future<DailyExcuse?> excuse(String id, String date) =>
      _guard(StorageFailure.read, () async {
        final row =
            await (_db.select(_db.dailyExcuses)..where(
                  (e) => e.constantId.equals(id) & e.logicalDate.equals(date),
                ))
                .getSingleOrNull();
        return row == null ? null : excuseFrom(row);
      });

  Future<void> insertTransition(
    LifecycleTransition value,
    LocalOperation operation,
  ) => _guard(StorageFailure.write, () {
    final row = transitionRow(value);
    return _outbox.commit(
      operation: operation,
      entity: 'lifecycle_transitions',
      key: jsonEncode([row.constantId, row.transitionNo]),
      action: 'insert',
      createdAt: row.occurredAt,
      payload: row.toJson(),
      write: () async {
        await _db.into(_db.lifecycleTransitions).insert(row);
      },
    );
  });

  Future<List<LifecycleTransition>> transitions(String id) =>
      _guard(StorageFailure.read, () async {
        final rows =
            await (_db.select(_db.lifecycleTransitions)
                  ..where((t) => t.constantId.equals(id))
                  ..orderBy([
                    (t) => OrderingTerm.asc(t.occurredAt),
                    (t) => OrderingTerm.asc(t.transitionNo),
                  ]))
                .get();
        return rows.map(transitionFrom).toList();
      });

  /// Drift emits these notifications only after the outer transaction commits.
  Stream<void> get scheduleChanges => _db
      .tableUpdates(
        TableUpdateQuery.onAllTables([
          _db.dailyConstants,
          _db.criteriaVersions,
          _db.lifecycleTransitions,
        ]),
      )
      .map((_) {});

  Future<ScheduleSnapshot> refreshSchedule(Clock clock) => _guard(
    StorageFailure.read,
    () => _db.transaction(() async {
      final time = await observe(clock);
      final parents = await constants();
      final events = <String, List<LifecycleTransition>>{};
      for (final row in await _db.select(_db.lifecycleTransitions).get()) {
        (events[row.constantId] ??= []).add(transitionFrom(row));
      }
      return ScheduleSnapshot(time, {
        for (final parent in parents)
          parent.id: ScheduleResolver(
            parent,
            events[parent.id] ?? const [],
            time,
          ),
      });
    }),
  );

  Future<TimeCheckpoint?> checkpoint() => _guard(StorageFailure.read, () async {
    final row = await _db.select(_db.timeCheckpoint).getSingleOrNull();
    return row == null ? null : TimeCheckpoint(row.acceptedThrough);
  });

  /// The outer commit gates publication even if the outbox savepoint succeeds.
  Future<TimeGuard> observe(Clock clock) => _guard(
    StorageFailure.write,
    () => _db.transaction(() async {
      final previous = await checkpoint();
      final result = TimeGuard.check(clock.nowUtcMs(), previous: previous);
      final boundary = result.checkpoint.acceptedThrough;
      if (!result.hasContradiction && boundary != previous?.acceptedThrough) {
        final row = CheckpointRow(
          id: TimeCheckpoint.id,
          acceptedThrough: boundary,
        );
        await _outbox.commit(
          operation: LocalOperation(const Uuid().v4()),
          entity: 'time_checkpoint',
          key: '1',
          action: 'put',
          createdAt: result.observedAt,
          payload: row.toJson(),
          write: () async {
            await _db.into(_db.timeCheckpoint).insertOnConflictUpdate(row);
          },
        );
      }
      return result;
    }),
  );
}
