import 'package:test/test.dart';

import '../../native_only.dart' if (dart.library.io) 'open_cases.dart' as open;
import '../../native_only.dart'
    if (dart.library.io) 'schema_cases.dart'
    as schema;

void main() {
  group('open', open.main);
  group('schema', schema.main);
}
