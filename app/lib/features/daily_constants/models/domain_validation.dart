// SDD-02-C. Keep integers distinguishable on JavaScript-backed Web as well as VM.
const maxSafeInteger = 9007199254740991;

/// Validate the numeric value before converting an exact whole number to int.
int measurementInteger(num value, {int minimum = 0}) {
  if (!value.isFinite ||
      value < minimum ||
      value > maxSafeInteger ||
      value % 1 != 0) {
    throw ArgumentError(
      'Expected a non-negative, exactly representable integer in range.',
    );
  }
  return value.toInt();
}

final _uuid = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  caseSensitive: false,
);

void checkConstantId(String id) {
  if (id.length != 36 || !_uuid.hasMatch(id)) {
    throw ArgumentError('Expected a constant UUID.');
  }
}

void checkOrdinal(int number, String name) {
  RangeError.checkValueInInterval(number, 1, maxSafeInteger, name);
}
