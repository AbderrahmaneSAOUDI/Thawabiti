import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/database/local_database.dart';
import 'core/localization/generated/app_localizations.dart';
import 'core/preferences/display_preferences.dart';
import 'core/theme/glass_theme.dart';
import 'core/time/clock.dart';
import 'features/daily_constants/repositories/daily_constants_repository.dart';
import 'features/daily_constants/screens/s_local_workspace.dart';
import 'features/daily_constants/services/daily_constants_service.dart';
import 'shared/widgets/c_glass_surface.dart';

/// Debug-only, in-memory data. This entry point never opens the personal store.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kDebugMode ||
      kIsWeb ||
      defaultTargetPlatform != TargetPlatform.android) {
    runApp(const MaterialApp(home: Scaffold(body: Text('Debug Android only'))));
    return;
  }
  final db = await LocalDatabase.open(NativeDatabase.memory());
  DisplayPreferencesStore? store;
  try {
    store = DisplayPreferencesStore(
      await SharedPreferences.getInstance(),
      'synthetic_display_preferences_v1',
    );
  } catch (_) {
    // The temporary preview still works if preferences are unavailable.
  }
  runApp(
    SyntheticWorkspaceApp(
      store: store,
      service: DailyConstantsService(
        DailyConstantsRepository(db),
        const SystemClock(),
      ),
    ),
  );
}

final class SyntheticWorkspaceApp extends StatefulWidget {
  const SyntheticWorkspaceApp({super.key, required this.service, this.store});
  final DailyConstantsService service;
  final DisplayPreferencesStore? store;
  @override
  State<SyntheticWorkspaceApp> createState() => _SyntheticWorkspaceAppState();
}

final class _SyntheticWorkspaceAppState extends State<SyntheticWorkspaceApp> {
  late DisplayPreferences preferences =
      widget.store?.load() ?? const DisplayPreferences();
  final messenger = GlobalKey<ScaffoldMessengerState>();

  void update(DisplayPreferences next) {
    setState(() => preferences = next);
    widget.store?.save(next).catchError((Object _) {
      final context = messenger.currentContext;
      if (mounted && context != null && context.mounted) {
        messenger.currentState?.showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).preferencesSaveError),
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    scaffoldMessengerKey: messenger,
    locale: Locale(preferences.language),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: buildThawabitiTheme(
      brightness: Brightness.light,
      glass: preferences.glass,
      language: preferences.language,
    ),
    darkTheme: buildThawabitiTheme(
      brightness: Brightness.dark,
      glass: preferences.glass,
      language: preferences.language,
    ),
    themeMode: preferences.theme,
    home: Builder(
      builder: (context) {
        final labels = AppLocalizations.of(context);
        final arabic = preferences.language == 'ar';
        return Banner(
          message: arabic ? 'تجريبي' : 'Synthetic',
          location: BannerLocation.topStart,
          child: LocalWorkspace(
            service: widget.service,
            notice: labels.syntheticTemporaryWarning,
            actions: [
              TextButton(
                onPressed: () => update(
                  preferences.copyWith(language: arabic ? 'en' : 'ar'),
                ),
                child: Text(arabic ? 'English' : 'العربية'),
              ),
              PopupMenuButton<ThemeMode>(
                tooltip: labels.theme,
                onSelected: (value) =>
                    update(preferences.copyWith(theme: value)),
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: ThemeMode.system,
                    child: Text(labels.themeSystem),
                  ),
                  PopupMenuItem(
                    value: ThemeMode.light,
                    child: Text(labels.themeLight),
                  ),
                  PopupMenuItem(
                    value: ThemeMode.dark,
                    child: Text(labels.themeDark),
                  ),
                ],
                icon: const Icon(Icons.palette_outlined),
              ),
              GlassLevelMenu(
                value: preferences.glass,
                onSelected: (glass) =>
                    update(preferences.copyWith(glass: glass)),
              ),
            ],
          ),
        );
      },
    ),
  );
}
