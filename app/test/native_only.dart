import 'package:test/test.dart';

/// Flutter compiles browser test imports before evaluating platform tags.
void main() {
  test(
    'SQLite suite',
    () {},
    skip: 'Native SQLite requires the VM. Run flutter test.',
  );
}
