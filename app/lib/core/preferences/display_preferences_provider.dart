import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'display_preferences.dart';

/// Optional SharedPreferences store; returns null safely if unavailable.
final displayPreferencesStoreProvider =
    FutureProvider<DisplayPreferencesStore?>((ref) async {
      try {
        final prefs = await SharedPreferences.getInstance();
        return DisplayPreferencesStore(prefs);
      } catch (_) {
        return null;
      }
    }, retry: (_, _) => null);

/// Single source of truth for persisted language, theme mode, and glass level.
/// Defaults safely to Arabic RTL, System theme, Full Glass before disk load.
final displayPreferencesProvider =
    NotifierProvider<DisplayPreferencesController, DisplayPreferences>(
      DisplayPreferencesController.new,
    );

final class DisplayPreferencesController extends Notifier<DisplayPreferences> {
  bool _userChanged = false;
  bool _loaded = false;
  void Function()? onSaveError;

  @override
  DisplayPreferences build() {
    ref.listen<AsyncValue<DisplayPreferencesStore?>>(
      displayPreferencesStoreProvider,
      (_, next) {
        final store = next.value;
        if (store != null && !_loaded && !_userChanged) {
          _loaded = true;
          state = store.load();
        }
      },
      fireImmediately: false,
    );
    final ready = ref.read(displayPreferencesStoreProvider).value;
    if (ready != null && !_userChanged) {
      _loaded = true;
      return ready.load();
    }
    return const DisplayPreferences();
  }

  Future<bool> update(DisplayPreferences next) async {
    _userChanged = true;
    state = next;
    final store = await ref.read(displayPreferencesStoreProvider.future);
    if (store == null) {
      onSaveError?.call();
      return false;
    }
    try {
      await store.save(next);
      return true;
    } catch (_) {
      onSaveError?.call();
      return false;
    }
  }

  void setLanguage(String language) {
    if (language != 'ar' && language != 'en') {
      throw ArgumentError.value(language, 'language');
    }
    unawaited(update(state.copyWith(language: language)));
  }

  void setTheme(ThemeMode mode) =>
      unawaited(update(state.copyWith(theme: mode)));

  void setGlass(GlassLevel level) =>
      unawaited(update(state.copyWith(glass: level)));
}
