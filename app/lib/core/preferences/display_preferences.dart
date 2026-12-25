import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Display preferences are independent from the daily constants database.
final class DisplayPreferences {
  const DisplayPreferences({
    this.language = 'ar',
    this.theme = ThemeMode.system,
  });

  final String language;
  final ThemeMode theme;

  DisplayPreferences copyWith({String? language, ThemeMode? theme}) =>
      DisplayPreferences(
        language: language ?? this.language,
        theme: theme ?? this.theme,
      );

  static DisplayPreferences decode(String? value) {
    if (value == null) return const DisplayPreferences();
    try {
      final json = jsonDecode(value);
      if (json is! Map<String, dynamic>) return const DisplayPreferences();
      final language = json['language'];
      final theme = json['theme'];
      return DisplayPreferences(
        language: language == 'en' ? 'en' : 'ar',
        theme:
            ThemeMode.values.where((mode) => mode.name == theme).firstOrNull ??
            ThemeMode.system,
      );
    } on FormatException {
      return const DisplayPreferences();
    }
  }

  String encode() => jsonEncode({'language': language, 'theme': theme.name});
}

/// Serialize writes so rapid changes cannot restore an older selection.
final class DisplayPreferencesStore {
  DisplayPreferencesStore(
    this._preferences, [
    this._key = 'display_preferences_v1',
  ]);
  final String _key;
  final SharedPreferences _preferences;
  Future<void> _pending = Future.value();

  DisplayPreferences load() {
    final value = _preferences.get(_key);
    return DisplayPreferences.decode(value is String ? value : null);
  }

  Future<void> save(DisplayPreferences value) {
    final write = _pending.then((_) async {
      if (!await _preferences.setString(_key, value.encode())) {
        throw StateError('Could not save display preferences');
      }
    });
    _pending = write.catchError((Object _) {});
    return write;
  }
}
