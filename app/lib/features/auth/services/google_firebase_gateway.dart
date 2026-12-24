import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'owner_auth_service.dart';

/// Android-only adapter. It never stores tokens or grants cloud permissions.
final class GoogleFirebaseGateway implements AuthGateway {
  GoogleFirebaseGateway();
  bool _initialized = false;

  void _checkPlatform() {
    if (kIsWeb ||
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
  Future<void> signOut() async {
    _checkPlatform();
    try {
      await FirebaseAuth.instance.signOut();
    } finally {
      if (_initialized) await GoogleSignIn.instance.signOut();
    }
  }
}
