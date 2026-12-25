import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:app/core/time/logical_calendar.dart';

import '../services/schedule_resolver.dart';

import 'package:app/core/database/local_database.dart';
import 'package:app/core/time/clock.dart';
import 'package:app/core/database/open_preview.dart'
    if (dart.library.io) 'package:app/core/database/open_native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/daily_constants_service.dart';
import 'daily_constants_repository.dart';

/// A single connection per application scope. Only preview hosts return null.
final databaseProvider = FutureProvider<LocalDatabase?>((ref) async {
  final db = await openStorage();
  if (db == null) return null;
  if (!ref.mounted) {
    await db.close();
    return null;
  }
  ref.onDispose(() {
    unawaited(
      db.close().catchError((Object _) {
        debugPrint('storage_close_failed');
      }),
    );
  });
  return db;
}, retry: (_, _) => null);

final repositoryProvider = FutureProvider<DailyConstantsRepository?>((
  ref,
) async {
  final db = await ref.watch(databaseProvider.future);
  return db == null ? null : DailyConstantsRepository(db);
}, retry: (_, _) => null);

final clockProvider = Provider<Clock>((ref) => const SystemClock());
final dailyConstantsServiceProvider = FutureProvider<DailyConstantsService?>((
  ref,
) async {
  final clock = ref.watch(clockProvider);
  final repository = await ref.watch(repositoryProvider.future);
  return repository == null ? null : DailyConstantsService(repository, clock);
}, retry: (_, _) => null);

/// Each invalidation disposes the previous listener and timer. Riverpod
/// ignores late completions from invalidated futures.
final scheduleProvider = FutureProvider.autoDispose<ScheduleSnapshot?>((
  ref,
) async {
  final clock = ref.watch(clockProvider);
  final repository = await ref.watch(repositoryProvider.future);
  if (!ref.mounted || repository == null) return null;
  Timer? timer;
  void refresh() {
    if (ref.mounted) ref.invalidateSelf();
  }

  final listener = AppLifecycleListener(
    onResume: refresh,
    onStateChange: (state) {
      if (state != AppLifecycleState.resumed) timer?.cancel();
    },
  );
  final changes = repository.scheduleChanges.listen((_) => refresh());
  ref.onDispose(() {
    timer?.cancel();
    listener.dispose();
    unawaited(changes.cancel());
  });
  final snapshot = await repository.refreshSchedule(clock);
  final time = snapshot.time;
  final state = WidgetsBinding.instance.lifecycleState;
  if (ref.mounted && (state == null || state == AppLifecycleState.resumed)) {
    var boundary = time.hasContradiction
        ? time.checkpoint.acceptedThrough
        : LogicalCalendar.dayEnd(time.logicalDate!);
    if (!time.hasContradiction) {
      for (final resolver in snapshot.schedules.values) {
        final activation = resolver.constant.activationAt;
        if (activation > time.observedAt && activation < boundary) {
          boundary = activation;
        }
        for (final version in resolver.constant.criteriaVersions) {
          if (version.effectiveAt > time.observedAt &&
              version.effectiveAt < boundary) {
            boundary = version.effectiveAt;
          }
        }
      }
    }
    timer = Timer(Duration(milliseconds: boundary - time.observedAt), refresh);
  }
  return snapshot;
}, retry: (_, _) => null);
