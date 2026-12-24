import 'package:app/core/services/app_version.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('thawabiti/app_version');

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('reads the installed package version', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          expect(call.method, 'version');
          return '1.2.3';
        });
    expect(await readAppVersion(), '1.2.3');
  });

  test('an unavailable platform channel does not break startup', () async {
    expect(await readAppVersion(), isNull);
  });
}
