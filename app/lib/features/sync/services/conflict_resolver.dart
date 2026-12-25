import 'dart:convert';

import '../models/mod_sync.dart';

/// Deterministic TRSP v1 conflict policy without timestamp-based last-write-wins
/// or automatic addition of differing numeric totals.
final class ConflictResolver {
  const ConflictResolver();

  ConflictResolution evaluate({
    required String localGeneration,
    required String activeGeneration,
    required String entityType,
    required String entityKey,
    required String localAction,
    required Map<String, Object?> localPayload,
    required String? cloudEntityType,
    required String? cloudEntityKey,
    required String? cloudAction,
    required Map<String, Object?>? cloudPayload,
    required bool cloudHasTombstone,
  }) {
    if (localGeneration != activeGeneration) {
      return const ConflictResolution(
        kind: ConflictKind.staleGeneration,
        action: ConflictAction.blockStaleGeneration,
        reason: 'Operation belongs to a superseded data generation.',
      );
    }
    if (cloudHasTombstone &&
        (cloudEntityType == 'daily_constants' ||
            entityType == 'daily_constants')) {
      return const ConflictResolution(
        kind: ConflictKind.tombstoneVsStaleEdit,
        action: ConflictAction.protectDeletion,
        reason: 'Constant was permanently deleted in the active generation.',
      );
    }
    // Excuse and daily record coexist on the same logical day.
    if ((entityType == 'daily_records' && cloudEntityType == 'daily_excuses') ||
        (entityType == 'daily_excuses' && cloudEntityType == 'daily_records')) {
      return const ConflictResolution(
        kind: ConflictKind.excuseAndRecordCoexist,
        action: ConflictAction.merge,
        reason: 'Excuse and daily record are independent facts.',
      );
    }
    if (cloudEntityType != null &&
        cloudEntityKey != null &&
        (cloudEntityType != entityType || cloudEntityKey != entityKey)) {
      return const ConflictResolution(
        kind: ConflictKind.independentMerge,
        action: ConflictAction.merge,
        reason: 'Independent entities can merge safely.',
      );
    }
    if (cloudPayload == null) {
      return const ConflictResolution(
        kind: ConflictKind.independentMerge,
        action: ConflictAction.merge,
        reason: 'No conflicting cloud version exists.',
      );
    }
    if (entityType == 'daily_records') {
      final localRemove = localAction == 'removeRecord';
      final cloudRemove = cloudAction == 'removeRecord' || cloudHasTombstone;
      if (localRemove != cloudRemove) {
        return const ConflictResolution(
          kind: ConflictKind.removeVsEdit,
          action: ConflictAction.requireUserChoice,
          reason: 'Record removal conflicts with an edit.',
        );
      }
      if (_sameFact(localPayload, cloudPayload, 'record')) {
        return const ConflictResolution(
          kind: ConflictKind.identicalValues,
          action: ConflictAction.unify,
          reason: 'Both devices recorded the same fact.',
        );
      }
      return const ConflictResolution(
        kind: ConflictKind.differentRecordTotals,
        action: ConflictAction.requireUserChoice,
        reason: 'Differing daily values require explicit user selection.',
      );
    }
    if (entityType == 'daily_excuses') {
      final localRemove = localAction == 'removeExcuse';
      final cloudRemove = cloudAction == 'removeExcuse' || cloudHasTombstone;
      if (localRemove != cloudRemove) {
        return const ConflictResolution(
          kind: ConflictKind.removeVsEdit,
          action: ConflictAction.requireUserChoice,
          reason: 'Excuse removal conflicts with an edit.',
        );
      }
      if (_sameFact(localPayload, cloudPayload, 'excuse')) {
        return const ConflictResolution(
          kind: ConflictKind.identicalValues,
          action: ConflictAction.unify,
          reason: 'Both devices saved the same excuse.',
        );
      }
      return const ConflictResolution(
        kind: ConflictKind.differentExcuses,
        action: ConflictAction.requireUserChoice,
        reason: 'Differing excuses require explicit user selection.',
      );
    }
    if (entityType == 'daily_constants') {
      final localIsDetails = localAction == 'details';
      final cloudIsDetails = cloudAction == 'details';
      final localIsCriteria = _isCriteriaAction(localAction);
      final cloudIsCriteria =
          cloudAction != null && _isCriteriaAction(cloudAction);
      if ((localIsDetails && cloudIsCriteria) ||
          (localIsCriteria && cloudIsDetails)) {
        return ConflictResolution(
          kind: ConflictKind.nameVsCriteria,
          action: ConflictAction.merge,
          reason: 'Metadata edits merge with criteria changes when valid.',
          mergedPayload: {'local': localPayload, 'cloud': cloudPayload},
        );
      }
      if (localIsCriteria && cloudIsCriteria) {
        return const ConflictResolution(
          kind: ConflictKind.conflictingCriteriaVersions,
          action: ConflictAction.blockUnsafeCriteria,
          reason: 'Concurrent criteria version changes cannot auto-merge.',
        );
      }
      if (_sameCanonical(localPayload['constant'], cloudPayload['constant'])) {
        return const ConflictResolution(
          kind: ConflictKind.identicalValues,
          action: ConflictAction.unify,
          reason: 'Constant details match.',
        );
      }
      return const ConflictResolution(
        kind: ConflictKind.differentConstantDetails,
        action: ConflictAction.requireUserChoice,
        reason: 'Conflicting constant details require explicit selection.',
      );
    }
    if (entityType == 'lifecycle_transitions') {
      if (_sameFact(localPayload, cloudPayload, 'transition')) {
        return const ConflictResolution(
          kind: ConflictKind.identicalValues,
          action: ConflictAction.unify,
          reason: 'Lifecycle transitions match.',
        );
      }
      return const ConflictResolution(
        kind: ConflictKind.conflictingLifecycleTransitions,
        action: ConflictAction.revalidateLifecycle,
        reason: 'Concurrent lifecycle transitions require revalidation.',
      );
    }
    if (entityType == 'criteria_versions') {
      if (_sameCanonical(localPayload, cloudPayload)) {
        return const ConflictResolution(
          kind: ConflictKind.identicalValues,
          action: ConflictAction.unify,
          reason: 'Criteria versions match.',
        );
      }
      return const ConflictResolution(
        kind: ConflictKind.conflictingCriteriaVersions,
        action: ConflictAction.blockUnsafeCriteria,
        reason: 'Concurrent criteria edits cannot auto-merge.',
      );
    }
    return const ConflictResolution(
      kind: ConflictKind.independentMerge,
      action: ConflictAction.merge,
      reason: 'No domain conflict rule blocked merging.',
    );
  }

  static bool _isCriteriaAction(String action) =>
      action == 'initial' ||
      action == 'schedule' ||
      action == 'editFuture' ||
      action == 'cancel';

  static bool _sameFact(
    Map<String, Object?> left,
    Map<String, Object?> right,
    String key,
  ) {
    final l = left[key] ?? left['fact'];
    final r = right[key] ?? right['fact'];
    if (l is Map && r is Map) {
      // Compare semantic fact values rather than device write timestamps.
      final ignore = const {
        'recorded_at',
        'updated_at',
        'recordedAt',
        'updatedAt',
      };
      final lf = {
        for (final e in l.entries)
          if (!ignore.contains(e.key)) e.key: e.value,
      };
      final rf = {
        for (final e in r.entries)
          if (!ignore.contains(e.key)) e.key: e.value,
      };
      return _sameCanonical(lf, rf);
    }
    return _sameCanonical(l, r);
  }

  static bool _sameCanonical(Object? a, Object? b) =>
      jsonEncode(_sort(a)) == jsonEncode(_sort(b));

  static Object? _sort(Object? value) {
    if (value is Map) {
      final keys = value.keys.map((k) => k.toString()).toList()..sort();
      return {for (final k in keys) k: _sort(value[k])};
    }
    if (value is List) return [for (final item in value) _sort(item)];
    return value;
  }
}
