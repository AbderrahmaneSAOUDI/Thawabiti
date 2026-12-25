import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../preferences/display_preferences_provider.dart';
import 'generated/app_localizations.dart';

final localeProvider = NotifierProvider<LocaleController, Locale>(
  LocaleController.new,
);

/// Delegates to [displayPreferencesProvider] so locale switching is immediate
/// and persisted through one single source of truth.
class LocaleController extends Notifier<Locale> {
  @override
  Locale build() => Locale(ref.watch(displayPreferencesProvider).language);

  void select(Locale locale) {
    if (!AppLocalizations.supportedLocales.contains(locale)) {
      throw ArgumentError.value(locale, 'locale');
    }
    ref
        .read(displayPreferencesProvider.notifier)
        .setLanguage(locale.languageCode);
    state = locale;
  }
}
