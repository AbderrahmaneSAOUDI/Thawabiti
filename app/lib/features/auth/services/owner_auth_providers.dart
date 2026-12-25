import 'package:app/features/daily_constants/repositories/repository_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/mod_owner_binding.dart';
import '../services/device_init_service.dart';

/// Never commit a real UID in source; pass explicitly only in trusted builds.
final approvedOwnerUidProvider = Provider<String?>((ref) {
  const configured = String.fromEnvironment('THAWABITI_APPROVED_OWNER_UID');
  return configured.trim().isEmpty ? null : configured;
});

final deviceInitServiceProvider = FutureProvider<DeviceInitService?>((
  ref,
) async {
  final db = await ref.watch(databaseProvider.future);
  return db == null ? null : DeviceInitService(db);
}, retry: (_, _) => null);

final deviceInitGateProvider = FutureProvider.autoDispose<DeviceInitStatus>((
  ref,
) async {
  final approved = ref.watch(approvedOwnerUidProvider);
  final clock = ref.watch(clockProvider);
  final service = await ref.watch(deviceInitServiceProvider.future);
  if (service == null) return DeviceInitStatus.uninitialized;
  return service.checkGate(approvedOwnerUid: approved, clock: clock);
}, retry: (_, _) => null);
