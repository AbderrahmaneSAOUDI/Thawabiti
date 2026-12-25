import '../models/mod_backup.dart';

/// Narrow cloud backup and staging-generation contract (`IMP-08C`).
abstract interface class BackupCloudRepository {
  Future<List<BackupManifest>> listBackups();
  Future<void> saveManifest(BackupManifest manifest);
  Future<void> uploadChunk(String backupId, BackupChunk chunk);
  Future<List<BackupChunk>> downloadChunks(String backupId);
  Future<void> deleteChunk(String backupId, int chunkIndex);
  Future<void> deleteManifest(String backupId);

  Future<void> enterRestoring({
    required String stagingGeneration,
    required int now,
  });
  Future<void> writeStagingSnapshot({
    required String stagingGeneration,
    required BackupSnapshot snapshot,
  });
  Future<void> enterSwitching({required int now});
  Future<void> promoteGeneration({
    required String stagingGeneration,
    required int nextCloudRevision,
    required int now,
  });
  Future<void> abortRestore({required int now});
}
