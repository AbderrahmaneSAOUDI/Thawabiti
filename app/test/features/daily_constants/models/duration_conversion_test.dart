import 'package:app/features/daily_constants/models/duration_conversion.dart';
import 'package:app/features/daily_constants/models/domain_validation.dart';
import 'package:test/test.dart';

void main() {
  test('decimal conversion uses exact integer arithmetic', () {
    expect(durationMilliseconds('1.5', 'h'), 5400000);
    expect(durationMilliseconds('0.5', 'min'), 30000);
    expect(durationMilliseconds('-30', 'min'), -1800000);
    expect(durationMilliseconds('0', 'ms'), 0);
    expect(durationMilliseconds(maxSafeInteger, 'ms'), maxSafeInteger);
    for (final value in ['0.5', 'NaN', 'Infinity', '9007199254740992']) {
      expect(() => durationMilliseconds(value, 'ms'), throwsArgumentError);
    }
    expect(() => durationMilliseconds('1', 'day'), throwsArgumentError);
  });
  test('approved quantity units convert exactly in both directions', () {
    for (final item in <(String, String, String, int)>[
      ('0.5', 'L', 'mL', 500),
      ('0.25', 'L', 'mL', 250),
      ('1.25', 'L', 'mL', 1250),
      ('0.001', 'L', 'mL', 1),
      ('0', 'L', 'mL', 0),
      ('1000', 'mL', 'L', 1),
      ('3000', 'mL', 'L', 3),
      ('0.5', 'km', 'm', 500),
      ('2.75', 'km', 'm', 2750),
      ('0.001', 'km', 'm', 1),
      ('1000', 'm', 'km', 1),
      ('3000', 'm', 'km', 3),
      ('2', 'custom', 'custom', 2),
    ]) {
      expect(quantityStorageInteger(item.$1, item.$2, item.$3), item.$4);
    }
    for (final item in <(String, String, String)>[
      ('0.0001', 'L', 'mL'),
      ('0.5', 'mL', 'mL'),
      ('2500', 'mL', 'L'),
      ('0.0001', 'km', 'm'),
      ('1500', 'm', 'km'),
      ('1', 'L', 'm'),
      ('1', 'min', 'L'),
      ('9007199254741', 'km', 'm'),
    ]) {
      expect(
        () => quantityStorageInteger(item.$1, item.$2, item.$3),
        throwsArgumentError,
      );
    }
  });
}
