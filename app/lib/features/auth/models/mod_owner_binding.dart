/// Fail-closed initialization state checked before opening the production UI.
enum DeviceInitStatus {
  uninitialized,
  ownerMismatch,
  clockContradiction,
  ready,
  storageUnavailable,
}

enum BindingFailure implements Exception {
  invalidOwnerUid,
  invalidGeneration,
  invalidRevision,
  ownerMismatch,
  untrustedTime,
  notInitialized,
}

/// Persisted binding between this installation and the explicitly approved owner.
/// String output intentionally redacts [ownerUid].
final class OwnerBinding {
  const OwnerBinding({
    required this.ownerUid,
    required this.deviceId,
    required this.currentGeneration,
    required this.initializedAt,
  });

  final String ownerUid;
  final String deviceId;
  final String currentGeneration;
  final int initializedAt;

  @override
  String toString() =>
      'OwnerBinding(deviceId: $deviceId, generation: $currentGeneration)';
}
