import 'package:app/core/services/firebase_bootstrap.dart';
import 'package:app/features/auth/services/device_onboarding_service.dart';
import 'package:app/features/auth/services/google_firebase_gateway.dart';
import 'package:app/features/auth/services/owner_auth_providers.dart';
import 'package:app/features/auth/services/owner_auth_service.dart';
import 'package:app/features/backup/repositories/backup_cloud_repository.dart';
import 'package:app/features/backup/repositories/firestore_backup_cloud_repository.dart';
import 'package:app/features/backup/services/backup_codec.dart';
import 'package:app/features/backup/services/backup_file_picker.dart';
import 'package:app/features/backup/services/backup_service.dart';
import 'package:app/features/backup/services/restore_service.dart';
import 'package:app/features/daily_constants/repositories/repository_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../repositories/cloud_repository.dart';
import '../repositories/firestore_cloud_repository.dart';
import '../repositories/sync_store.dart';
import 'sync_engine.dart';

final _configuredFirestore = Expando<bool>('thawabiti_firestore_configured');

/// Initializes Firebase once via Riverpod so Firestore providers rebuild
/// deterministically when initialization completes instead of caching `null`.
final firebaseInitializedProvider = FutureProvider<bool>(
  (ref) => initializeFirebase(),
  retry: (_, _) => null,
);

/// Returns Firestore configured with offline persistence disabled so SQLite
/// remains the single authoritative local write queue (TRSP v1).
/// Strictly fails closed unless `firebaseInitializedProvider` resolves `true`
/// (even if `Firebase.apps` was pre-populated outside `initializeFirebase`).
final firestoreInstanceProvider = Provider<FirebaseFirestore?>((ref) {
  final initialized = ref.watch(firebaseInitializedProvider).value ?? false;
  if (kIsWeb ||
      defaultTargetPlatform != TargetPlatform.android ||
      !initialized) {
    return null;
  }
  final instance = FirebaseFirestore.instance;
  if (_configuredFirestore[instance] != true) {
    instance.settings = const Settings(persistenceEnabled: false);
    _configuredFirestore[instance] = true;
  }
  return instance;
});

final ownerAuthServiceProvider = Provider<OwnerAuthService>(
  (ref) => OwnerAuthService(
    GoogleFirebaseGateway(
      firebaseEnabled: ref.watch(firebaseInitializedProvider).value ?? false,
    ),
  ),
);

final cloudRepositoryProvider = Provider<CloudRepository?>((ref) {
  final firestore = ref.watch(firestoreInstanceProvider);
  final ownerUid = ref.watch(approvedOwnerUidProvider);
  if (firestore == null || ownerUid == null) return null;
  return FirestoreCloudRepository(firestore: firestore, ownerUid: ownerUid);
});

final backupCloudRepositoryProvider = Provider<BackupCloudRepository?>((ref) {
  final firestore = ref.watch(firestoreInstanceProvider);
  final ownerUid = ref.watch(approvedOwnerUidProvider);
  if (firestore == null || ownerUid == null) return null;
  return FirestoreBackupCloudRepository(
    firestore: firestore,
    ownerUid: ownerUid,
  );
});

final syncStoreProvider = FutureProvider<SyncStore?>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  final repo = await ref.watch(repositoryProvider.future);
  if (db == null || repo == null) return null;
  return SyncStore(db, repo);
}, retry: (_, _) => null);

final syncEngineProvider = FutureProvider<SyncEngine?>((ref) async {
  final cloud = ref.watch(cloudRepositoryProvider);
  final store = await ref.watch(syncStoreProvider.future);
  if (cloud == null || store == null) return null;
  return SyncEngine(
    auth: ref.watch(ownerAuthServiceProvider),
    cloud: cloud,
    store: store,
    clock: ref.watch(clockProvider),
  );
}, retry: (_, _) => null);

final backupServiceProvider = Provider<BackupService?>((ref) {
  final backupCloud = ref.watch(backupCloudRepositoryProvider);
  return backupCloud == null ? null : BackupService(backupCloud);
});

final backupCodecProvider = Provider<BackupCodec>((ref) => BackupCodec());

final backupFilePickerProvider = Provider<BackupFilePicker>(
  (ref) => const DeviceBackupFilePicker(),
);

final restoreServiceProvider = Provider<RestoreService?>((ref) {
  final cloud = ref.watch(cloudRepositoryProvider);
  final backupCloud = ref.watch(backupCloudRepositoryProvider);
  final backupService = ref.watch(backupServiceProvider);
  if (cloud == null || backupCloud == null || backupService == null) {
    return null;
  }
  return RestoreService(
    auth: ref.watch(ownerAuthServiceProvider),
    cloud: cloud,
    backupCloud: backupCloud,
    backupService: backupService,
    codec: ref.watch(backupCodecProvider),
  );
});

final deviceOnboardingServiceProvider =
    FutureProvider<DeviceOnboardingService?>((ref) async {
      final cloud = ref.watch(cloudRepositoryProvider);
      final init = await ref.watch(deviceInitServiceProvider.future);
      if (cloud == null || init == null) return null;
      return DeviceOnboardingService(
        auth: ref.watch(ownerAuthServiceProvider),
        cloud: cloud,
        init: init,
        clock: ref.watch(clockProvider),
        syncEngine: await ref.watch(syncEngineProvider.future),
        backupCloud: ref.watch(backupCloudRepositoryProvider),
        targetDb: await ref.watch(databaseProvider.future),
      );
    }, retry: (_, _) => null);
