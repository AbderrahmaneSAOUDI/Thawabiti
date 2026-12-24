/// The gateway supplies an identity only after an interactive sign-in.
abstract interface class AuthGateway {
  Future<String> signIn();

  /// Refreshes the active session with the authentication server.
  Future<String?> refreshSessionUid();
  Future<void> signOut();
}

enum OwnerAuthFailure {
  ownerNotApproved,
  unauthorized,
  invalidIdentity,
  networkUnavailable,
}

/// Identity discovery never grants access: it always ends the session and
/// requires a separate explicit owner approval before [signInOwner].
final class OwnerAuthService {
  const OwnerAuthService(this._gateway);
  final AuthGateway _gateway;

  Future<String> discoverUid() async {
    try {
      final uid = await _gateway.signIn();
      if (uid.isEmpty || uid.trim() != uid) {
        throw OwnerAuthFailure.invalidIdentity;
      }
      return uid;
    } finally {
      await _gateway.signOut();
    }
  }

  Future<void> signInOwner(String? approvedUid) async {
    if (approvedUid == null ||
        approvedUid.isEmpty ||
        approvedUid.trim() != approvedUid) {
      await _gateway.signOut();
      throw OwnerAuthFailure.ownerNotApproved;
    }
    try {
      final actual = await _gateway.signIn();
      if (actual != approvedUid) throw OwnerAuthFailure.unauthorized;
    } catch (_) {
      await _gateway.signOut();
      rethrow;
    }
  }

  Future<void> signOut() => _gateway.signOut();

  /// For cloud access, cached sessions are insufficient until refreshed.
  Future<void> verifySession(String? approvedUid) async {
    if (approvedUid == null ||
        approvedUid.isEmpty ||
        approvedUid.trim() != approvedUid) {
      await _gateway.signOut();
      throw OwnerAuthFailure.ownerNotApproved;
    }
    try {
      if (await _gateway.refreshSessionUid() != approvedUid) {
        throw OwnerAuthFailure.unauthorized;
      }
    } on OwnerAuthFailure catch (error) {
      if (error != OwnerAuthFailure.networkUnavailable) {
        await _gateway.signOut();
      }
      rethrow;
    } catch (_) {
      await _gateway.signOut();
      rethrow;
    }
  }
}
