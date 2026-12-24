import 'package:flutter/services.dart';

/// The installed Android package is the authority, including build overrides.
Future<String?> readAppVersion() async {
  try {
    final version = await const MethodChannel('thawabiti/app_version')
        .invokeMethod<String>('version');
    return version == null || version.trim().isEmpty ? null : version;
  } on PlatformException {
    return null;
  } on MissingPluginException {
    return null;
  }
}
