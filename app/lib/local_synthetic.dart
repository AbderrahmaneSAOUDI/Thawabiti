import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'core/database/local_database.dart';
import 'core/localization/generated/app_localizations.dart';
import 'core/time/clock.dart';
import 'features/daily_constants/repositories/daily_constants_repository.dart';
import 'features/daily_constants/screens/s_local_workspace.dart';
import 'features/daily_constants/services/daily_constants_service.dart';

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
  runApp(
    SyntheticWorkspaceApp(
      service: DailyConstantsService(
        DailyConstantsRepository(db),
        const SystemClock(),
      ),
    ),
  );
}

final class SyntheticWorkspaceApp extends StatefulWidget {
  const SyntheticWorkspaceApp({super.key, required this.service});
  final DailyConstantsService service;
  @override
  State<SyntheticWorkspaceApp> createState() => _SyntheticWorkspaceAppState();
}

final class _SyntheticWorkspaceAppState extends State<SyntheticWorkspaceApp> {
  bool arabic = true;
  ThemeMode theme = ThemeMode.system;
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    locale: Locale(arabic ? 'ar' : 'en'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: ThemeData(useMaterial3: true),
    darkTheme: ThemeData(useMaterial3: true, brightness: Brightness.dark),
    themeMode: theme,
    home: Banner(
      message: arabic ? 'تجريبي' : 'Synthetic',
      location: BannerLocation.topStart,
      child: LocalWorkspace(
        service: widget.service,
        actions: [
          TextButton(
            onPressed: () => setState(() => arabic = !arabic),
            child: Text(arabic ? 'English' : 'العربية'),
          ),
          IconButton(
            onPressed: () => setState(
              () => theme = theme == ThemeMode.dark
                  ? ThemeMode.light
                  : ThemeMode.dark,
            ),
            icon: const Icon(Icons.brightness_6),
          ),
        ],
      ),
    ),
  );
}
