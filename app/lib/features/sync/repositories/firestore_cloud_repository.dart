import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/mod_sync.dart';
import 'cloud_repository.dart';

/// Maps local entity keys (`uuid` or JSON pairs `[id, qualifier]`) to the
/// canonical Firestore document IDs enforced by `firestore_trsp_v1.rules.template`.
String canonicalFirestoreDocId(String entityType, String entityKey) {
  if (entityType == 'time_checkpoint') return '1';
  if (entityType == 'daily_constants') return entityKey;
  if (entityKey.startsWith('[')) {
    final decoded = jsonDecode(entityKey);
    if (decoded is List && decoded.length == 2) {
      return '${decoded[0]}__${decoded[1]}';
    }
  }
  return entityKey;
}

/// Converts canonical Firestore document IDs (`cid__qualifier`) back to the
/// JSON-pair keys stored in SQLite `sync_outbox` and `sync_metadata`.
String localEntityKeyFromFirestore(String entityType, String entityKey) {
  if (entityType == 'daily_constants' || entityType == 'time_checkpoint') {
    return entityKey;
  }
  if (entityKey.startsWith('[')) return entityKey;
  final index = entityKey.indexOf('__');
  if (index <= 0 || index + 2 >= entityKey.length) return entityKey;
  final part1 = entityKey.substring(0, index);
  final part2 = entityKey.substring(index + 2);
  if (entityType == 'criteria_versions' ||
      entityType == 'lifecycle_transitions') {
    final parsed = int.tryParse(part2);
    return parsed == null ? entityKey : jsonEncode([part1, parsed]);
  }
  return jsonEncode([part1, part2]);
}

/// Extracts the exact entity document body expected by TRSP v1 Firestore rules.
/// `recording_writes.dart` persists daily records and excuses under `'fact'`.
Map<String, dynamic> extractFirestoreEntityBody(
  String entityType,
  Map<String, Object?> payload,
  String operationId,
  int revision,
) {
  final nested = switch (entityType) {
    'daily_constants' => payload['constant'],
    'daily_records' => payload['record'] ?? payload['fact'],
    'daily_excuses' => payload['excuse'] ?? payload['fact'],
    'lifecycle_transitions' => payload['transition'],
    _ => payload,
  };
  final base = nested is Map
      ? Map<String, dynamic>.from(nested)
      : Map<String, dynamic>.from(payload);
  return {
    ...base,
    'last_operation_id': operationId,
    'entity_revision': revision,
  };
}

/// Canonical tombstone document IDs:
/// - `daily_constants`: deterministic `daily_constants__{constant_id}`
/// - `daily_records` / `daily_excuses` / `criteria_versions`: revision-qualified
///   `{entity_type}__{doc_id}__{deletion_revision}` to allow repeated removal
///   after re-recording within the 90-day retention window without collision.
String canonicalTombstoneDocId({
  required String entityType,
  required String entityKey,
  required int deletionRevision,
}) {
  final docId = canonicalFirestoreDocId(entityType, entityKey);
  if (entityType == 'daily_constants') return '${entityType}__$docId';
  return '${entityType}__${docId}__$deletionRevision';
}

String firestoreCollectionFor(String entityType) => switch (entityType) {
  'daily_constants' => 'constants',
  'criteria_versions' => 'criteria_versions',
  'daily_records' => 'daily_records',
  'daily_excuses' => 'daily_excuses',
  'lifecycle_transitions' => 'lifecycle_transitions',
  'time_checkpoint' => 'time_checkpoint',
  _ => throw SyncFailure.validationFailed,
};

SyncFailure mapFirestoreError(Object error) {
  if (error is SyncFailure) return error;
  if (error is FirebaseException) {
    return switch (error.code) {
      'unauthenticated' => SyncFailure.unauthenticated,
      'permission-denied' => SyncFailure.permissionDenied,
      'resource-exhausted' => SyncFailure.quotaExceeded,
      'unavailable' || 'deadline-exceeded' => SyncFailure.networkUnavailable,
      'aborted' ||
      'already-exists' ||
      'failed-precondition' => SyncFailure.conflict,
      'invalid-argument' => SyncFailure.validationFailed,
      _ => SyncFailure.networkUnavailable,
    };
  }
  return SyncFailure.validationFailed;
}

int _readTimestampMs(Object? value) {
  if (value is int) return value;
  if (value is Timestamp) return value.millisecondsSinceEpoch;
  return 0;
}

/// Production Cloud Firestore adapter for TRSP v1.
/// Configure [FirebaseFirestore.settings] with `persistenceEnabled: false`
/// so SQLite remains the sole authoritative local offline store.
final class FirestoreCloudRepository implements CloudRepository {
  FirestoreCloudRepository({required this._firestore, required this._ownerUid});

  final FirebaseFirestore _firestore;
  final String _ownerUid;

  DocumentReference<Map<String, dynamic>> get _stateDoc => _firestore
      .collection('owners')
      .doc(_ownerUid)
      .collection('sync_state')
      .doc('current');

  CollectionReference<Map<String, dynamic>> _genCol(
    String generation,
    String collection,
  ) => _firestore
      .collection('owners')
      .doc(_ownerUid)
      .collection('generations')
      .doc(generation)
      .collection(collection);

  DocumentReference<Map<String, dynamic>> get _clockProbeDoc => _firestore
      .collection('owners')
      .doc(_ownerUid)
      .collection('clock_probe')
      .doc('current');

  static SyncStateSnapshot _parseState(Map<String, dynamic> data) =>
      SyncStateSnapshot(
        activeGeneration: data['active_generation'] as String,
        stagingGeneration: data['staging_generation'] as String?,
        cloudRevision: (data['cloud_revision'] as num).toInt(),
        minAvailableRevision: (data['min_available_revision'] as num).toInt(),
        cloudSchemaVersion: (data['cloud_schema_version'] as num).toInt(),
        syncProtocolVersion: (data['sync_protocol_version'] as num).toInt(),
        maintenanceState: MaintenanceState.fromDb(
          data['maintenance_state'] as String,
        ),
        updatedAt: _readTimestampMs(data['updated_at']),
      );

  static CloudOperationReceipt _parseReceipt(Map<String, dynamic> data) =>
      CloudOperationReceipt(
        operationId: data['operation_id'] as String,
        dataGeneration: data['data_generation'] as String,
        cloudRevision: (data['cloud_revision'] as num).toInt(),
        entityType: data['entity_type'] as String,
        entityKey: data['entity_key'] as String,
        deviceId: data['device_id'] as String,
        operationType: data['operation_type'] as String,
        createdAt: _readTimestampMs(data['created_at']),
      );

  static CloudTombstone _parseTombstone(Map<String, dynamic> data) =>
      CloudTombstone(
        entityType: data['entity_type'] as String,
        entityKey: data['entity_key'] as String,
        deletionRevision: (data['deletion_revision'] as num).toInt(),
        operationId: data['operation_id'] as String,
        deletedAt: _readTimestampMs(data['deleted_at']),
        dataGeneration: data['data_generation'] as String,
      );

  @override
  Future<SyncStateSnapshot?> readSyncState() async {
    try {
      final doc = await _stateDoc.get(const GetOptions(source: Source.server));
      final data = doc.data();
      return data == null ? null : _parseState(data);
    } catch (error) {
      throw mapFirestoreError(error);
    }
  }

  @override
  Future<SyncStateSnapshot> bootstrapSyncState({
    required String generation,
    required int now,
  }) async {
    try {
      final data = <String, dynamic>{
        'active_generation': generation,
        'staging_generation': null,
        'cloud_revision': 0,
        'min_available_revision': 0,
        'cloud_schema_version': cloudSchemaVersion,
        'sync_protocol_version': syncProtocolVersion,
        'maintenance_state': MaintenanceState.idle.dbValue,
        'updated_at': now,
      };
      await _firestore.runTransaction((tx) async {
        final existing = await tx.get(_stateDoc);
        if (existing.exists) throw SyncFailure.conflict;
        tx.set(_stateDoc, data);
      });
      return _parseState(data);
    } catch (error) {
      throw mapFirestoreError(error);
    }
  }

  @override
  Future<List<CloudChange>> pullChanges({
    required String generation,
    required int afterRevision,
    required int limit,
  }) async {
    try {
      final query = await _genCol(generation, 'sync_operations')
          .where('cloud_revision', isGreaterThan: afterRevision)
          .orderBy('cloud_revision')
          .limit(limit)
          .get(const GetOptions(source: Source.server));

      final results = <CloudChange>[];
      for (final opSnap in query.docs) {
        final op = opSnap.data();
        final entityType = op['entity_type'] as String;
        final entityKey = op['entity_key'] as String;
        final opType = op['operation_type'] as String;
        final rev = (op['cloud_revision'] as num).toInt();
        final opId = op['operation_id'] as String;
        final docId = canonicalFirestoreDocId(entityType, entityKey);

        if (opType == 'delete' ||
            (entityType == 'criteria_versions' && opType == 'cancel')) {
          final tId = canonicalTombstoneDocId(
            entityType: entityType,
            entityKey: docId,
            deletionRevision: rev,
          );
          final tSnap = await _genCol(
            generation,
            'tombstones',
          ).doc(tId).get(const GetOptions(source: Source.server));
          final tData = tSnap.data();
          results.add(
            CloudChange(
              revision: rev,
              entityType: entityType,
              entityKey: localEntityKeyFromFirestore(entityType, entityKey),
              operationId: opId,
              operationType: opType,
              tombstone: tData == null ? null : _parseTombstone(tData),
            ),
          );
          continue;
        }

        final docSnap = await _genCol(
          generation,
          firestoreCollectionFor(entityType),
        ).doc(docId).get(const GetOptions(source: Source.server));
        final payload = docSnap.data();
        Map<String, Object?>? structured;
        if (payload != null) {
          if (entityType == 'daily_constants') {
            structured = {'constant': payload};
            if (const {
              'create',
              'insert',
              'initial',
              'schedule',
              'editFuture',
              'update',
            }.contains(opType)) {
              final criteriaSnap = await _genCol(generation, 'criteria_versions')
                  .where('constant_id', isEqualTo: docId)
                  .get(const GetOptions(source: Source.server));
              if (criteriaSnap.docs.isNotEmpty) {
                structured['criteriaList'] = [
                  for (final doc in criteriaSnap.docs) doc.data(),
                ];
              }
            }
          } else {
            structured = switch (entityType) {
              'daily_records' => {'record': payload},
              'daily_excuses' => {'excuse': payload},
              'lifecycle_transitions' => {'transition': payload},
              _ => payload,
            };
          }
        }
        results.add(
          CloudChange(
            revision: rev,
            entityType: entityType,
            entityKey: localEntityKeyFromFirestore(entityType, entityKey),
            operationId: opId,
            operationType: opType,
            data: structured,
          ),
        );
      }
      return results;
    } catch (error) {
      throw mapFirestoreError(error);
    }
  }

  @override
  Future<CloudOperationReceipt?> readOperationReceipt({
    required String generation,
    required String operationId,
  }) async {
    try {
      final doc = await _genCol(
        generation,
        'sync_operations',
      ).doc(operationId).get(const GetOptions(source: Source.server));
      final data = doc.data();
      return data == null ? null : _parseReceipt(data);
    } catch (error) {
      throw mapFirestoreError(error);
    }
  }

  @override
  Future<CloudOperationReceipt> applyMutation({
    required CloudOperationPayload mutation,
  }) async {
    final generation = mutation.dataGeneration;
    final opRef = _genCol(
      generation,
      'sync_operations',
    ).doc(mutation.operationId);
    final docId = canonicalFirestoreDocId(
      mutation.entityType,
      mutation.entityKey,
    );
    final collection = firestoreCollectionFor(mutation.entityType);
    final entityRef = _genCol(generation, collection).doc(docId);

    try {
      // Idempotency check before any multi-step criteria cancellation commit.
      final preExisting = await opRef.get(
        const GetOptions(source: Source.server),
      );
      if (preExisting.exists) {
        return _parseReceipt({
          ...preExisting.data()!,
          'entity_key': mutation.entityKey,
        });
      }

      // Within TRSP v1 rules, deleting a cancelled future criteria version
      // (`version_no > 1`) requires its own atomic tombstone + sync_operation.
      final removedVersion =
          mutation.entityType == 'daily_constants' &&
              mutation.operationType == 'cancel'
          ? mutation.payload['removedVersion']
          : null;
      if (removedVersion is int && removedVersion > 1) {
        final cvOpId = '${mutation.operationId}__cv';
        final cvDocId = '${docId}__$removedVersion';
        final cvOpRef = _genCol(generation, 'sync_operations').doc(cvOpId);
        final cvRef = _genCol(generation, 'criteria_versions').doc(cvDocId);
        await _firestore.runTransaction((tx) async {
          final stateSnap = await tx.get(_stateDoc);
          final stateData = stateSnap.data();
          if (stateData == null) throw SyncFailure.generationMismatch;
          final state = _parseState(stateData);
          if (state.maintenanceState != MaintenanceState.idle) {
            throw SyncFailure.maintenanceActive;
          }
          if (state.activeGeneration != generation) {
            throw SyncFailure.generationMismatch;
          }
          if ((await tx.get(cvOpRef)).exists) return;
          if (mutation.baseRevision != null) {
            final parentSnap = await tx.get(entityRef);
            if (parentSnap.exists) {
              final remoteRev =
                  (parentSnap.data()?['entity_revision'] as num?)?.toInt() ?? 0;
              if (remoteRev > mutation.baseRevision!) {
                throw SyncFailure.conflict;
              }
            }
          }
          final cvSnap = await tx.get(cvRef);
          if (!cvSnap.exists) return;
          final vNo = (cvSnap.data()?['version_no'] as num?)?.toInt();
          if (vNo == null || vNo <= 1 || vNo != removedVersion) {
            throw SyncFailure.validationFailed;
          }
          final nextRev = state.cloudRevision + 1;
          final tId = canonicalTombstoneDocId(
            entityType: 'criteria_versions',
            entityKey: cvDocId,
            deletionRevision: nextRev,
          );
          tx.set(_genCol(generation, 'tombstones').doc(tId), {
            'entity_type': 'criteria_versions',
            'entity_key': cvDocId,
            'deletion_revision': nextRev,
            'operation_id': cvOpId,
            'deleted_at': mutation.createdAt,
            'data_generation': generation,
          });
          tx.delete(cvRef);
          tx.set(cvOpRef, {
            'operation_id': cvOpId,
            'device_id': mutation.deviceId,
            'entity_type': 'criteria_versions',
            'entity_key': cvDocId,
            'operation_type': 'cancel',
            'data_generation': generation,
            'cloud_revision': nextRev,
            'created_at': mutation.createdAt,
          });
          tx.update(_stateDoc, {
            'cloud_revision': nextRev,
            'updated_at': mutation.createdAt,
          });
        });
      }

      return await _firestore.runTransaction((tx) async {
        final stateSnap = await tx.get(_stateDoc);
        final stateData = stateSnap.data();
        if (stateData == null) throw SyncFailure.generationMismatch;
        final state = _parseState(stateData);
        if (state.maintenanceState != MaintenanceState.idle) {
          throw SyncFailure.maintenanceActive;
        }
        if (state.activeGeneration != generation) {
          throw SyncFailure.generationMismatch;
        }
        final existingOp = await tx.get(opRef);
        if (existingOp.exists) {
          return _parseReceipt({
            ...existingOp.data()!,
            'entity_key': mutation.entityKey,
          });
        }

        final constantId = _resolveConstantId(
          mutation.entityType,
          mutation.entityKey,
          mutation.payload,
        );
        if (constantId != null) {
          final tRef = _genCol(
            generation,
            'tombstones',
          ).doc('daily_constants__$constantId');
          if ((await tx.get(tRef)).exists) throw SyncFailure.conflict;
        }

        final nextRev = state.cloudRevision + 1;
        final isDeleteOp =
            mutation.operationType == 'removeRecord' ||
            mutation.operationType == 'removeExcuse' ||
            mutation.operationType == 'delete' ||
            (mutation.entityType == 'criteria_versions' &&
                mutation.operationType == 'cancel');

        final currentEntity = await tx.get(entityRef);
        if (mutation.baseRevision != null && currentEntity.exists) {
          final remoteRev =
              (currentEntity.data()?['entity_revision'] as num?)?.toInt() ?? 0;
          if (remoteRev > mutation.baseRevision!) {
            throw SyncFailure.conflict;
          }
        }

        final opType = isDeleteOp
            ? (mutation.operationType == 'cancel' ? 'cancel' : 'delete')
            : _normalizeOperationType(mutation.operationType);

        if (isDeleteOp) {
          if (mutation.entityType == 'criteria_versions') {
            final vNo = (currentEntity.data()?['version_no'] as num?)?.toInt();
            if (vNo == null || vNo <= 1) throw SyncFailure.validationFailed;
          }
          final tId = canonicalTombstoneDocId(
            entityType: mutation.entityType,
            entityKey: docId,
            deletionRevision: nextRev,
          );
          tx.set(_genCol(generation, 'tombstones').doc(tId), {
            'entity_type': mutation.entityType,
            'entity_key': docId,
            'deletion_revision': nextRev,
            'operation_id': mutation.operationId,
            'deleted_at': mutation.createdAt,
            'data_generation': generation,
          });
          if (currentEntity.exists) tx.delete(entityRef);
        } else {
          final body = extractFirestoreEntityBody(
            mutation.entityType,
            mutation.payload,
            mutation.operationId,
            nextRev,
          );
          tx.set(entityRef, body);
          if (mutation.entityType == 'daily_constants') {
            final criteria = mutation.payload['criteria'];
            if (criteria is Map<String, dynamic>) {
              final cid = criteria['constant_id'] as String;
              final vNo = criteria['version_no'];
              tx.set(
                _genCol(generation, 'criteria_versions').doc('${cid}__$vNo'),
                {
                  ...criteria,
                  'last_operation_id': mutation.operationId,
                  'entity_revision': nextRev,
                },
              );
            }
          }
        }

        final receiptData = <String, dynamic>{
          'operation_id': mutation.operationId,
          'device_id': mutation.deviceId,
          'entity_type': mutation.entityType,
          'entity_key': docId,
          'operation_type': opType,
          'data_generation': generation,
          'cloud_revision': nextRev,
          'created_at': mutation.createdAt,
          if (mutation.baseRevision != null)
            'base_revision': mutation.baseRevision,
        };
        tx.set(opRef, receiptData);
        tx.update(_stateDoc, {
          'cloud_revision': nextRev,
          'updated_at': mutation.createdAt,
        });
        return _parseReceipt({
          ...receiptData,
          'entity_key': mutation.entityKey,
        });
      });
    } catch (error) {
      throw mapFirestoreError(error);
    }
  }

  @override
  Future<CloudTombstone?> readTombstone({
    required String generation,
    required String entityType,
    required String entityKey,
  }) async {
    try {
      final docId = canonicalFirestoreDocId(entityType, entityKey);
      if (entityType == 'daily_constants') {
        final snap = await _genCol(generation, 'tombstones')
            .doc('daily_constants__$docId')
            .get(const GetOptions(source: Source.server));
        final data = snap.data();
        return data == null ? null : _parseTombstone(data);
      }
      final query = await _genCol(generation, 'tombstones')
          .where('entity_type', isEqualTo: entityType)
          .where('entity_key', isEqualTo: docId)
          .orderBy('deletion_revision', descending: true)
          .limit(1)
          .get(const GetOptions(source: Source.server));
      if (query.docs.isEmpty) return null;
      return _parseTombstone(query.docs.first.data());
    } catch (error) {
      throw mapFirestoreError(error);
    }
  }

  @override
  Future<CloudTombstone> commitConstantDeletion({
    required String generation,
    required String operationId,
    required String deviceId,
    required String constantId,
    required int deletedAt,
  }) async {
    final opRef = _genCol(generation, 'sync_operations').doc(operationId);
    final tRef = _genCol(
      generation,
      'tombstones',
    ).doc('daily_constants__$constantId');
    try {
      return await _firestore.runTransaction((tx) async {
        final stateSnap = await tx.get(_stateDoc);
        final stateData = stateSnap.data();
        if (stateData == null) throw SyncFailure.generationMismatch;
        final state = _parseState(stateData);
        if (state.maintenanceState != MaintenanceState.idle) {
          throw SyncFailure.maintenanceActive;
        }
        if (state.activeGeneration != generation) {
          throw SyncFailure.generationMismatch;
        }
        final existingT = await tx.get(tRef);
        if (existingT.exists) return _parseTombstone(existingT.data()!);

        final nextRev = state.cloudRevision + 1;
        final tombstoneData = <String, dynamic>{
          'entity_type': 'daily_constants',
          'entity_key': constantId,
          'deletion_revision': nextRev,
          'operation_id': operationId,
          'deleted_at': deletedAt,
          'data_generation': generation,
        };
        tx.set(tRef, tombstoneData);
        tx.set(opRef, {
          'operation_id': operationId,
          'device_id': deviceId,
          'entity_type': 'daily_constants',
          'entity_key': constantId,
          'operation_type': 'delete',
          'data_generation': generation,
          'cloud_revision': nextRev,
          'created_at': deletedAt,
        });
        tx.update(_stateDoc, {
          'cloud_revision': nextRev,
          'updated_at': deletedAt,
        });
        return _parseTombstone(tombstoneData);
      });
    } catch (error) {
      throw mapFirestoreError(error);
    }
  }

  @override
  Future<int> cleanupTombstonedDescendants({
    required String generation,
    required String constantId,
    required int limit,
  }) async {
    try {
      var remaining = limit;
      final batch = _firestore.batch();
      var count = 0;
      for (final col in const [
        'criteria_versions',
        'daily_records',
        'daily_excuses',
        'lifecycle_transitions',
      ]) {
        if (remaining <= 0) break;
        final snap = await _genCol(generation, col)
            .where('constant_id', isEqualTo: constantId)
            .limit(remaining)
            .get(const GetOptions(source: Source.server));
        for (final doc in snap.docs) {
          batch.delete(doc.reference);
          count++;
          remaining--;
        }
      }
      if (remaining > 0) {
        final parentRef = _genCol(generation, 'constants').doc(constantId);
        final parent = await parentRef.get(
          const GetOptions(source: Source.server),
        );
        if (parent.exists) {
          batch.delete(parentRef);
          count++;
        }
      }
      if (count > 0) await batch.commit();
      return count;
    } catch (error) {
      throw mapFirestoreError(error);
    }
  }

  @override
  Future<int> cleanupExpiredOperations({
    required String generation,
    required int beforeRevision,
    required int limit,
  }) async {
    try {
      final snap = await _genCol(generation, 'sync_operations')
          .where('cloud_revision', isLessThan: beforeRevision)
          .limit(limit)
          .get(const GetOptions(source: Source.server));
      if (snap.docs.isEmpty) return 0;
      final batch = _firestore.batch();
      for (final doc in snap.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
      return snap.docs.length;
    } catch (error) {
      throw mapFirestoreError(error);
    }
  }

  @override
  Future<int> verifyServerTime() async {
    try {
      await _clockProbeDoc.set({'server_time': FieldValue.serverTimestamp()});
      final snap = await _clockProbeDoc.get(
        const GetOptions(source: Source.server),
      );
      final value = snap.data()?['server_time'];
      if (value is! Timestamp) throw SyncFailure.clockContradiction;
      return value.millisecondsSinceEpoch;
    } catch (error) {
      throw mapFirestoreError(error);
    }
  }

  static String? _resolveConstantId(
    String entityType,
    String entityKey,
    Map<String, Object?> payload,
  ) {
    if (entityType == 'daily_constants') return entityKey;
    if (entityType == 'time_checkpoint') return null;
    if (entityKey.startsWith('[')) {
      final decoded = jsonDecode(entityKey);
      if (decoded is List && decoded.isNotEmpty && decoded.first is String) {
        return decoded.first as String;
      }
    }
    for (final nested in payload.values) {
      if (nested is Map && nested['constant_id'] is String) {
        return nested['constant_id'] as String;
      }
    }
    return null;
  }

  static String _normalizeOperationType(String action) => switch (action) {
    'setValue' ||
    'adjustValue' ||
    'setViolation' ||
    'confirmAbstinence' => 'put',
    'saveExcuse' => 'put',
    'insert' ||
    'put' ||
    'update' ||
    'delete' ||
    'create' ||
    'details' ||
    'initial' ||
    'schedule' ||
    'editFuture' ||
    'cancel' => action,
    _ => 'update',
  };
}
