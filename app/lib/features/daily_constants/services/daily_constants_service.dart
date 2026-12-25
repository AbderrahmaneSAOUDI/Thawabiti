import 'package:app/core/time/clock.dart';

import '../models/mod_constant_change.dart';
import '../models/mod_daily_constant.dart';
import '../models/mod_lifecycle_transition.dart';
import '../models/recording_request.dart';
import 'completion_evaluator.dart';
import 'schedule_resolver.dart';
import 'weekly_quota_evaluator.dart';
import 'statistics.dart';
import 'measurement_report.dart';
import '../repositories/daily_constants_repository.dart';

final class DailyConstantsService {
  const DailyConstantsService(this._repository, this._clock);
  final DailyConstantsRepository _repository;
  final Clock _clock;

  Future<ConstantStatistics> statistics(String id) =>
      _repository.statistics(id, _clock);

  Future<List<({String name, ConstantStatistics statistics})>>
  statisticsSnapshot() => _repository.statisticsSnapshot(_clock);

  Future<OverallStatistics> overallStatistics() =>
      _repository.overallStatistics(_clock);

  Future<MeasurementReport> measurementReport(
    String id,
    String first,
    String last,
  ) => _repository.measurementReport(id, first, last, _clock);

  Future<void> changeLifecycle({
    required String operationId,
    required String id,
    required LifecycleState target,
    String? reason,
  }) => _repository.changeLifecycle(
    operationId: operationId,
    id: id,
    target: target,
    reason: reason,
    clock: _clock,
  );

  Future<void> record(RecordingRequest request) =>
      _repository.applyRecording(request, _clock);
  Future<void> removeDailyRecord({
    required String operationId,
    required String id,
    required String date,
  }) => record(
    RecordingRequest(
      operationId: operationId,
      constantId: id,
      date: date,
      action: RecordingAction.removeRecord,
    ),
  );
  Future<void> removeExcuse({
    required String operationId,
    required String id,
    required String date,
  }) => record(
    RecordingRequest(
      operationId: operationId,
      constantId: id,
      date: date,
      action: RecordingAction.removeExcuse,
    ),
  );
  Future<void> setDailyValue({
    required String operationId,
    required String id,
    required String date,
    required Object value,
    String? unit,
    bool confirmAfterActivation = false,
  }) => record(
    RecordingRequest(
      operationId: operationId,
      constantId: id,
      date: date,
      action: RecordingAction.setValue,
      value: value,
      unit: unit,
      confirmAfterActivation: confirmAfterActivation,
    ),
  );
  Future<void> adjustDailyValue({
    required String operationId,
    required String id,
    required String date,
    required Object delta,
    String? unit,
    bool confirmAfterActivation = false,
  }) => record(
    RecordingRequest(
      operationId: operationId,
      constantId: id,
      date: date,
      action: RecordingAction.adjustValue,
      value: delta,
      unit: unit,
      confirmAfterActivation: confirmAfterActivation,
    ),
  );
  Future<void> setAbstinenceViolation({
    required String operationId,
    required String id,
    required String date,
    required bool violation,
  }) => record(
    RecordingRequest(
      operationId: operationId,
      constantId: id,
      date: date,
      action: RecordingAction.setViolation,
      value: violation,
    ),
  );
  Future<void> confirmAbstinence({
    required String operationId,
    required String id,
    required String date,
  }) => record(
    RecordingRequest(
      operationId: operationId,
      constantId: id,
      date: date,
      action: RecordingAction.confirmAbstinence,
    ),
  );
  Future<void> saveExcuse({
    required String operationId,
    required String id,
    required String date,
    String? reason,
  }) => record(
    RecordingRequest(
      operationId: operationId,
      constantId: id,
      date: date,
      action: RecordingAction.saveExcuse,
      reason: reason,
    ),
  );
  Future<DailyEvaluation> evaluateDay(String id, String date) =>
      _repository.evaluateDay(id, date, _clock);
  Future<WeeklyQuotaEvaluation?> evaluateWeek(String id, String date) =>
      _repository.evaluateWeek(id, date, _clock);

  Future<DailyConstant?> constant(String id) => _repository.constant(id);
  Future<List<DailyConstant>> constants() => _repository.constants();
  Future<ScheduleSnapshot> schedule() => _repository.refreshSchedule(_clock);
  Future<
    ({
      ScheduleSnapshot snapshot,
      Map<String, DailyEvaluation> daily,
      Map<String, WeeklyQuotaEvaluation> weekly,
    })
  >
  todayFacts() => _repository.todayFacts(_clock);
  Future<ChangePreview> preview(ConstantChange request) =>
      _repository.preview(request, _clock);
  Future<ChangeReceipt> createConstant(
    CreateConstant request, {
    ChangePreview? confirmed,
  }) => _repository.applyChange(request, _clock, confirmed: confirmed);
  Future<ChangeReceipt> updateDetails(UpdateDetails request) =>
      _repository.applyChange(request, _clock);
  Future<ChangeReceipt> updateActivation(
    UpdateInitial request, {
    ChangePreview? confirmed,
  }) => _repository.applyChange(request, _clock, confirmed: confirmed);
  Future<ChangeReceipt> updateInitialCriteria(
    UpdateInitial request, {
    ChangePreview? confirmed,
  }) => _repository.applyChange(request, _clock, confirmed: confirmed);
  Future<ChangeReceipt> scheduleCriteriaChange(
    ScheduleCriteria request, {
    ChangePreview? confirmed,
  }) => _repository.applyChange(request, _clock, confirmed: confirmed);
  Future<ChangeReceipt> editCriteriaChange(
    EditFuture request, {
    ChangePreview? confirmed,
  }) => _repository.applyChange(request, _clock, confirmed: confirmed);
  Future<ChangeReceipt> cancelCriteriaChange(
    CancelCriteria request, {
    ChangePreview? confirmed,
  }) => _repository.applyChange(request, _clock, confirmed: confirmed);
}
