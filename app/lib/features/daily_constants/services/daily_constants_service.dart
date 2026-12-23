import 'package:app/core/time/clock.dart';

import '../models/mod_constant_change.dart';
import '../models/mod_daily_constant.dart';
import '../repositories/daily_constants_repository.dart';

final class DailyConstantsService {
  const DailyConstantsService(this._repository, this._clock);
  final DailyConstantsRepository _repository;
  final Clock _clock;

  Future<DailyConstant?> constant(String id) => _repository.constant(id);
  Future<List<DailyConstant>> constants() => _repository.constants();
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
