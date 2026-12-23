import 'domain_validation.dart';

/// Converts a decimal string exactly; existing millisecond inputs remain valid.
int durationMilliseconds(Object? value, String? unit) {
  final factor = switch (unit) {
    null || 'ms' => 1,
    'min' => 60000,
    'h' => 3600000,
    _ => throw ArgumentError('Unsupported duration unit.'),
  };
  return exactUnitInteger(value, factor, 1);
}

/// Exact decimal conversion to an integer in the original storage unit.
int quantityStorageInteger(
  Object? value,
  String? inputUnit,
  String storageUnit,
) {
  if (inputUnit == null) throw ArgumentError('Unit required.');
  if (inputUnit == storageUnit) return exactUnitInteger(value, 1, 1);
  final factors = <String, int>{'mL': 1, 'L': 1000, 'm': 1, 'km': 1000};
  final compatible =
      (inputUnit == 'mL' || inputUnit == 'L') &&
          (storageUnit == 'mL' || storageUnit == 'L') ||
      (inputUnit == 'm' || inputUnit == 'km') &&
          (storageUnit == 'm' || storageUnit == 'km');
  if (!compatible) throw ArgumentError('Incompatible units.');
  return exactUnitInteger(value, factors[inputUnit]!, factors[storageUnit]!);
}

int exactUnitInteger(
  Object? value,
  int numeratorFactor,
  int denominatorFactor,
) {
  if (value is num && (!value.isFinite || value % 1 != 0)) {
    throw ArgumentError('Use an exact decimal string for fractional input.');
  }
  final text = value.toString();
  final match = RegExp(r'^(-?)([0-9]+)(?:\.([0-9]+))?$').firstMatch(text);
  if (match == null || text.length > 100) {
    throw ArgumentError('Invalid decimal.');
  }
  final decimals = match.group(3) ?? '';
  final denominator =
      BigInt.from(10).pow(decimals.length) * BigInt.from(denominatorFactor);
  final numerator =
      BigInt.parse('${match.group(2)}$decimals') *
      BigInt.from(numeratorFactor) *
      (match.group(1) == '-' ? -BigInt.one : BigInt.one);
  if (numerator.remainder(denominator) != BigInt.zero) {
    throw ArgumentError('Fractional storage unit.');
  }
  final result = numerator ~/ denominator;
  if (result.abs() > BigInt.from(maxSafeInteger)) {
    throw ArgumentError('Overflow.');
  }
  return result.toInt();
}
