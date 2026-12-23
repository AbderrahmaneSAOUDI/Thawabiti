import 'dart:convert';

/// One stable identity per user action; retry with the exact same request.
enum RecordingAction {
  setValue,
  adjustValue,
  setViolation,
  confirmAbstinence,
  saveExcuse,
  removeRecord,
  removeExcuse,
}

final class RecordingRequest {
  const RecordingRequest({
    required this.operationId,
    required this.constantId,
    required this.date,
    required this.action,
    this.value,
    this.unit,
    this.confirmAfterActivation = false,
    this.reason,
  });
  final String operationId;
  final String constantId;
  final String date;
  final RecordingAction action;

  /// bool for Boolean/violation; integer for numeric or UTC milliseconds for Time.
  final Object? value;
  final String? unit;
  final bool confirmAfterActivation;
  final String? reason;
  String get identity => jsonEncode([
    constantId,
    date,
    action.name,
    value,
    unit,
    confirmAfterActivation,
    reason,
  ]);
}
