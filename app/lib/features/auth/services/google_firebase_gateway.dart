import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'owner_auth_service.dart';

/// Android-only adapter. It never stores tokens or grants cloud permissions.
final class GoogleFirebaseGateway implements AuthGateway {
  GoogleFirebaseGateway({
    this._firebaseEnabled = const bool.fromEnvironment(
      'THAWABITI_FIREBASE_CONFIGURED',
    ),
  });
  final bool _firebaseEnabled;
  bool _initialized = false;

  void _checkPlatform() {
    if (!_firebaseEnabled ||
        kIsWeb ||
        defaultTargetPlatform != TargetPlatform.android ||
        Firebase.apps.isEmpty) {
      throw StateError('Android Firebase initialization required.');
    }
  }

  @override
  Future<String> signIn() async {
    _checkPlatform();
    final google = GoogleSignIn.instance;
    if (!_initialized) {
      await google.initialize();
      _initialized = true;
    }
    final account = await google.authenticate();
    final idToken = account.authentication.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw StateError('Google identity token unavailable.');
    }
    final result = await FirebaseAuth.instance.signInWithCredential(
      GoogleAuthProvider.credential(idToken: idToken),
    );
    final uid = result.user?.uid;
    if (uid == null || uid.isEmpty) {
      throw StateError('Firebase identity unavailable.');
    }
    return uid;
  }

  @override
  Future<String?> refreshSessionUid() async {
    _checkPlatform();
    final auth = FirebaseAuth.instance;
    final user = auth.currentUser;
    if (user == null) return null;
    String? token;
    try {
      token = await user.getIdToken(true);
    } on FirebaseAuthException catch (error) {
      if (error.code == 'network-request-failed') {
        throw OwnerAuthFailure.networkUnavailable;
      }
      rethrow;
    }
    if (token == null || token.isEmpty || auth.currentUser?.uid != user.uid) {
      return null;
    }
    return user.uid;
  }

  @override
  Future<void> signOut() async {
    _checkPlatform();
    try {
      await FirebaseAuth.instance.signOut();
    } finally {
      if (_initialized) await GoogleSignIn.instance.signOut();
    }
  }
}
