import 'package:test/test.dart';

import '../../../native_only.dart'
    if (dart.library.io) 'file_persistence_cases.dart'
    as filepersistence;
import '../../../native_only.dart'
    if (dart.library.io) 'round_trip_cases.dart'
    as roundtrip;
import '../../../native_only.dart'
    if (dart.library.io) 'transaction_cases.dart'
    as transaction;

void main() {
  group('file_persistence', filepersistence.main);
  group('round_trip', roundtrip.main);
  group('transaction', transaction.main);
}
