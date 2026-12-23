import 'dart:async';

import 'package:app/core/database/open_preview.dart'
    if (dart.library.io) 'package:app/core/database/open_native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'daily_constants_repository.dart';

/// A single connection per application scope. Only preview hosts return null.
final repositoryProvider = FutureProvider<DailyConstantsRepository?>((
  ref,
) async {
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
  return DailyConstantsRepository(db);
}, retry: (_, _) => null);
