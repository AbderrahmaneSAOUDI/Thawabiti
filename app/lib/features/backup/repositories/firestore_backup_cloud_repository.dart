import 'package:app/features/sync/models/mod_sync.dart';
import 'package:app/features/sync/repositories/firestore_cloud_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/mod_backup.dart';
import 'backup_cloud_repository.dart';

int _ts(Object? value) {
  if (value is int) return value;
  if (value is Timestamp) return value.millisecondsSinceEpoch;
  return 0;
}

/// Production Firestore implementation of [BackupCloudRepository] for Spark
/// chunked backups and staged historical generation restores.
final class FirestoreBackupCloudRepository implements BackupCloudRepository {
  FirestoreBackupCloudRepository({
    required this._firestore,
    required this._ownerUid,
  });

  final FirebaseFirestore _firestore;
  final String _ownerUid;

  DocumentReference<Map<String, dynamic>> get _stateDoc => _firestore
      .collection('owners')
      .doc(_ownerUid)
      .collection('sync_state')
      .doc('current');

  CollectionReference<Map<String, dynamic>> get _backups =>
      _firestore.collection('owners').doc(_ownerUid).collection('backups');

  CollectionReference<Map<String, dynamic>> _genCol(
    String generation,
    String col,
  ) => _firestore
      .collection('owners')
      .doc(_ownerUid)
      .collection('generations')
      .doc(generation)
      .collection(col);

  @override
  Future<List<BackupManifest>> listBackups() async {
    try {
      final snap = await _backups.get(const GetOptions(source: Source.server));
      return [for (final doc in snap.docs) _fromManifestData(doc.data())];
    } catch (error) {
      throw mapFirestoreError(error);
    }
  }

  @override
  Future<void> saveManifest(BackupManifest manifest) async {
    try {
      await _backups.doc(manifest.backupId).set({
        'backup_id': manifest.backupId,
        'backup_type': manifest.backupType.name,
        'backup_format_version': manifest.backupFormatVersion,
        'schema_version': manifest.schemaVersion,
        'specification_version': manifest.specificationVersion,
        'app_version': manifest.appVersion,
        'source_generation': manifest.sourceGeneration,
        'source_revision': manifest.sourceRevision,
        'created_at': manifest.createdAt,
        'completed_at': manifest.completedAt,
        'chunk_count': manifest.chunkCount,
        'total_bytes': manifest.totalBytes,
        'checksum': manifest.checksum,
        'status': manifest.status.dbValue,
        if (manifest.logicalWeek != null) 'logical_week': manifest.logicalWeek,
      }, SetOptions(merge: true));
    } catch (error) {
      throw mapFirestoreError(error);
    }
  }

  @override
  Future<void> uploadChunk(String backupId, BackupChunk chunk) async {
    try {
      await _backups
          .doc(backupId)
          .collection('chunks')
          .doc('${chunk.chunkIndex}')
          .set({
            'chunk_index': chunk.chunkIndex,
            'data': chunk.data,
            'byte_length': chunk.byteLength,
            'checksum': chunk.checksum,
          });
    } catch (error) {
      throw mapFirestoreError(error);
    }
  }

  @override
  Future<List<BackupChunk>> downloadChunks(String backupId) async {
    try {
      final snap = await _backups
          .doc(backupId)
          .collection('chunks')
          .orderBy('chunk_index')
          .get(const GetOptions(source: Source.server));
      return [
        for (final doc in snap.docs)
          BackupChunk(
            chunkIndex: (doc.data()['chunk_index'] as num).toInt(),
            data: doc.data()['data'] as String,
            byteLength: (doc.data()['byte_length'] as num).toInt(),
            checksum: doc.data()['checksum'] as String,
          ),
      ];
    } catch (error) {
      throw mapFirestoreError(error);
    }
  }

  @override
  Future<void> deleteChunk(String backupId, int chunkIndex) async {
    try {
      await _backups
          .doc(backupId)
          .collection('chunks')
          .doc('$chunkIndex')
          .delete();
    } catch (error) {
      throw mapFirestoreError(error);
    }
  }

  @override
  Future<void> deleteManifest(String backupId) async {
    try {
      await _backups.doc(backupId).delete();
    } catch (error) {
      throw mapFirestoreError(error);
    }
  }

  @override
  Future<void> enterRestoring({
    required String stagingGeneration,
    required int now,
  }) async {
    try {
      await _stateDoc.update({
        'maintenance_state': MaintenanceState.restoring.dbValue,
        'staging_generation': stagingGeneration,
        'updated_at': now,
      });
    } catch (error) {
      throw mapFirestoreError(error);
    }
  }

  @override
  Future<void> writeStagingSnapshot({
    required String stagingGeneration,
    required BackupSnapshot snapshot,
  }) async {
    try {
      final writes =
          <
            ({
              DocumentReference<Map<String, dynamic>> ref,
              Map<String, dynamic> data,
            })
          >[];
      void addAll(
        String col,
        String entityType,
        List<Map<String, Object?>> rows,
      ) {
        for (final row in rows) {
          final key = switch (entityType) {
            'daily_constants' => row['id'] as String,
            'criteria_versions' =>
              '${row['constant_id']}__${row['version_no']}',
            'daily_records' ||
            'daily_excuses' => '${row['constant_id']}__${row['logical_date']}',
            'lifecycle_transitions' =>
              '${row['constant_id']}__${row['transition_no']}',
            _ => throw BackupFailure.invalidSnapshotData,
          };
          writes.add((
            ref: _genCol(stagingGeneration, col).doc(key),
            data: {...row, 'last_operation_id': 'restore-$stagingGeneration'},
          ));
        }
      }

      addAll('constants', 'daily_constants', snapshot.constants);
      addAll(
        'criteria_versions',
        'criteria_versions',
        snapshot.criteriaVersions,
      );
      addAll('daily_records', 'daily_records', snapshot.dailyRecords);
      addAll('daily_excuses', 'daily_excuses', snapshot.dailyExcuses);
      addAll(
        'lifecycle_transitions',
        'lifecycle_transitions',
        snapshot.lifecycleTransitions,
      );
      if (snapshot.timeCheckpoint != null) {
        writes.add((
          ref: _genCol(stagingGeneration, 'time_checkpoint').doc('1'),
          data: {
            ...snapshot.timeCheckpoint!,
            'last_operation_id': 'restore-$stagingGeneration',
          },
        ));
      }
      for (final t in snapshot.tombstones) {
        final eType = t['entity_type'] as String;
        final eKey = t['entity_key'] as String;
        final delRev = (t['deletion_revision'] as num).toInt();
        final tId = canonicalTombstoneDocId(
          entityType: eType,
          entityKey: eKey,
          deletionRevision: delRev,
        );
        writes.add((
          ref: _genCol(stagingGeneration, 'tombstones').doc(tId),
          data: {...t, 'data_generation': stagingGeneration},
        ));
      }

      // Keep batches comfortably below Firestore's 500-write limit.
      const batchLimit = 400;
      for (var i = 0; i < writes.length; i += batchLimit) {
        final batch = _firestore.batch();
        final slice = writes.sublist(
          i,
          i + batchLimit > writes.length ? writes.length : i + batchLimit,
        );
        for (final entry in slice) {
          batch.set(entry.ref, entry.data);
        }
        await batch.commit();
      }
    } catch (error) {
      throw mapFirestoreError(error);
    }
  }

  @override
  Future<void> enterSwitching({required int now}) async {
    try {
      await _stateDoc.update({
        'maintenance_state': MaintenanceState.switching.dbValue,
        'updated_at': now,
      });
    } catch (error) {
      throw mapFirestoreError(error);
    }
  }

  @override
  Future<void> promoteGeneration({
    required String stagingGeneration,
    required int nextCloudRevision,
    required int now,
  }) async {
    try {
      await _stateDoc.update({
        'active_generation': stagingGeneration,
        'staging_generation': null,
        'maintenance_state': MaintenanceState.idle.dbValue,
        'cloud_revision': nextCloudRevision,
        'updated_at': now,
      });
    } catch (error) {
      throw mapFirestoreError(error);
    }
  }

  @override
  Future<void> abortRestore({required int now}) async {
    try {
      await _stateDoc.update({
        'staging_generation': null,
        'maintenance_state': MaintenanceState.idle.dbValue,
        'updated_at': now,
      });
    } catch (error) {
      throw mapFirestoreError(error);
    }
  }

  static BackupManifest _fromManifestData(Map<String, dynamic> data) =>
      BackupManifest(
        backupId: data['backup_id'] as String,
        backupType: BackupType.values.firstWhere(
          (t) => t.name == data['backup_type'],
        ),
        backupFormatVersion: (data['backup_format_version'] as num).toInt(),
        schemaVersion: (data['schema_version'] as num).toInt(),
        specificationVersion:
            (data['specification_version'] as String?) ?? '4.0.0',
        appVersion: (data['app_version'] as String?) ?? '',
        sourceGeneration: data['source_generation'] as String,
        sourceRevision: (data['source_revision'] as num).toInt(),
        createdAt: _ts(data['created_at']),
        completedAt: data['completed_at'] == null
            ? null
            : _ts(data['completed_at']),
        chunkCount: (data['chunk_count'] as num).toInt(),
        totalBytes: (data['total_bytes'] as num).toInt(),
        checksum: data['checksum'] as String,
        status: BackupStatus.fromDb(data['status'] as String),
        logicalWeek: data['logical_week'] as String?,
      );
}
