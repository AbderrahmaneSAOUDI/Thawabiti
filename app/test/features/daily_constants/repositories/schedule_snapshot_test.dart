import 'package:test/test.dart';

import '../../../native_only.dart'
    if (dart.library.io) 'schedule_snapshot_cases.dart'
    as snapshot;

void main() {
  group('schedule_snapshot', snapshot.main);
}
