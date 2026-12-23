import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Enable only after verifying the Android project's ownership and free plan.
Future<bool> initializeFirebase({
  bool configured = const bool.fromEnvironment('THAWABITI_FIREBASE_CONFIGURED'),
}) async {
  if (kIsWeb ||
      defaultTargetPlatform != TargetPlatform.android ||
      !configured) {
    return false;
  }

  try {
    await Firebase.initializeApp();
    debugPrint('Firebase initialization succeeded.');
    return true;
  } on Exception {
    // Do not log configuration details or block local startup.
    debugPrint('Firebase initialization unavailable.');
    return false;
  }
}
