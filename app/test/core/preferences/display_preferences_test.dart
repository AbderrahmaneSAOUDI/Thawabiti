import 'package:app/core/preferences/display_preferences.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'restores language, theme and glass level independently of domain data',
    () async {
      SharedPreferences.setMockInitialValues({});
      final store = DisplayPreferencesStore(
        await SharedPreferences.getInstance(),
      );
      expect(store.load().language, 'ar');
      expect(store.load().theme, ThemeMode.system);
      expect(store.load().glass, GlassLevel.full);
      for (final level in GlassLevel.values) {
        await store.save(
          DisplayPreferences(
            language: 'en',
            theme: ThemeMode.dark,
            glass: level,
          ),
        );
        final reloaded = DisplayPreferencesStore(
          await SharedPreferences.getInstance(),
        ).load();
        expect(reloaded.language, 'en');
        expect(reloaded.theme, ThemeMode.dark);
        expect(reloaded.glass, level);
      }
    },
  );

  test('rapid writes persist the last choice', () async {
    SharedPreferences.setMockInitialValues({});
    final store = DisplayPreferencesStore(
      await SharedPreferences.getInstance(),
    );
    await Future.wait([
      store.save(
        const DisplayPreferences(
          language: 'en',
          theme: ThemeMode.dark,
          glass: GlassLevel.solid,
        ),
      ),
      store.save(
        const DisplayPreferences(
          language: 'ar',
          theme: ThemeMode.light,
          glass: GlassLevel.reduced,
        ),
      ),
    ]);
    expect(store.load().language, 'ar');
    expect(store.load().theme, ThemeMode.light);
    expect(store.load().glass, GlassLevel.reduced);
  });

  test('invalid or legacy stored preferences fall back safely', () async {
    SharedPreferences.setMockInitialValues({
      'display_preferences_v1': 'not json',
    });
    var store = DisplayPreferencesStore(await SharedPreferences.getInstance());
    expect(store.load().language, 'ar');
    expect(store.load().theme, ThemeMode.system);
    expect(store.load().glass, GlassLevel.full);
    SharedPreferences.setMockInitialValues({
      'display_preferences_v1': '{"language":"en","theme":"dark"}',
    });
    store = DisplayPreferencesStore(await SharedPreferences.getInstance());
    expect(store.load().language, 'en');
    expect(store.load().theme, ThemeMode.dark);
    expect(store.load().glass, GlassLevel.full);
    SharedPreferences.setMockInitialValues({'display_preferences_v1': 42});
    store = DisplayPreferencesStore(await SharedPreferences.getInstance());
    expect(store.load().language, 'ar');
    expect(
      DisplayPreferences.decode(
        '{"language":"fr","theme":"invalid","glass":"ultra"}',
      ).theme,
      ThemeMode.system,
    );
    expect(DisplayPreferences.decode('{"language":"fr"}').language, 'ar');
    expect(
      DisplayPreferences.decode('{"glass":"ultra"}').glass,
      GlassLevel.full,
    );
  });
}
