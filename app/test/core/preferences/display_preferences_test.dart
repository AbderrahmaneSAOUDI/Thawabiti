import 'package:app/core/preferences/display_preferences.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('restores language and theme independently of domain data', () async {
    SharedPreferences.setMockInitialValues({});
    final store = DisplayPreferencesStore(
      await SharedPreferences.getInstance(),
    );
    expect(store.load().language, 'ar');
    expect(store.load().theme, ThemeMode.system);
    await store.save(
      const DisplayPreferences(language: 'en', theme: ThemeMode.dark),
    );
    final reloaded = DisplayPreferencesStore(
      await SharedPreferences.getInstance(),
    ).load();
    expect(reloaded.language, 'en');
    expect(reloaded.theme, ThemeMode.dark);
  });

  test('rapid writes persist the last choice', () async {
    SharedPreferences.setMockInitialValues({});
    final store = DisplayPreferencesStore(
      await SharedPreferences.getInstance(),
    );
    await Future.wait([
      store.save(
        const DisplayPreferences(language: 'en', theme: ThemeMode.dark),
      ),
      store.save(
        const DisplayPreferences(language: 'ar', theme: ThemeMode.light),
      ),
    ]);
    expect(store.load().language, 'ar');
    expect(store.load().theme, ThemeMode.light);
  });

  test('invalid stored preferences fall back to supported defaults', () async {
    SharedPreferences.setMockInitialValues({
      'display_preferences_v1': 'not json',
    });
    var store = DisplayPreferencesStore(await SharedPreferences.getInstance());
    expect(store.load().language, 'ar');
    expect(store.load().theme, ThemeMode.system);
    SharedPreferences.setMockInitialValues({'display_preferences_v1': 42});
    store = DisplayPreferencesStore(await SharedPreferences.getInstance());
    expect(store.load().language, 'ar');
    expect(
      DisplayPreferences.decode('{"language":"fr","theme":"invalid"}').theme,
      ThemeMode.system,
    );
    expect(DisplayPreferences.decode('{"language":"fr"}').language, 'ar');
  });
}
