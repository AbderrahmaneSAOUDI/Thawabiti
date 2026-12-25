import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/preferences/display_preferences.dart';
import 'core/theme/glass_theme.dart';
import 'shared/widgets/c_glass_surface.dart';

import 'core/localization/generated/app_localizations.dart';
import 'core/time/logical_calendar.dart';
import 'core/time/mod_recurrence.dart';
import 'core/time/time_guard.dart';
import 'features/daily_constants/models/mod_criteria_version.dart';
import 'features/daily_constants/models/mod_daily_constant.dart';
import 'features/daily_constants/models/mod_measurement.dart';
import 'features/daily_constants/screens/s_local_preview_shell.dart';
import 'features/daily_constants/screens/s_statistics_overview.dart';
import 'features/daily_constants/services/statistics.dart';
import 'features/daily_constants/services/completion_evaluator.dart';
import 'features/daily_constants/services/schedule_resolver.dart';

/// Synthetic Web-only preview. No SQLite, Firebase or user data is opened.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb) {
    runApp(
      const MaterialApp(
        home: Scaffold(body: Center(child: Text('Web preview only'))),
      ),
    );
    return;
  }
  final now = DateTime.now().millisecondsSinceEpoch;
  final start = LogicalCalendar.dayStart(LogicalCalendar.logicalDate(now));
  const id = '00000000-0000-4000-8000-000000000001';
  final version = CriteriaVersion(
    constantId: id,
    versionNo: 1,
    measurement: const Measurement.boolean(),
    recurrence: const Recurrence.daily(),
    effectiveAt: start,
    createdAt: start - 1,
    updatedAt: now,
  );
  final sample = DailyConstant(
    id: id,
    name: 'مثال تجريبي',
    activationAt: start,
    lastVersionNo: 1,
    createdAt: start - 1,
    updatedAt: now,
    criteriaVersions: [version],
  );
  final time = TimeGuard.check(now);
  final schedule = ScheduleResolver(sample, [], time);
  final dailyResults = time.logicalDate == null
      ? <String, DailyEvaluation>{}
      : {
          id: const CompletionEvaluator().evaluate(
            schedule.resolveDay(time.logicalDate!),
          ),
        };
  DisplayPreferencesStore? store;
  var storageFailed = false;
  try {
    store = DisplayPreferencesStore(await SharedPreferences.getInstance());
  } catch (_) {
    storageFailed = true;
  }
  runApp(
    SyntheticPreviewApp(
      store: store,
      storageFailed: storageFailed,
      dailyResults: dailyResults,
      statistics: [
        StatisticsEntry(
          sample.name,
          deriveConstantStatistics([], currentUnit: StreakUnit.day),
        ),
      ],
      snapshot: ScheduleSnapshot(time, {id: schedule}),
    ),
  );
}

final class SyntheticPreviewApp extends StatefulWidget {
  const SyntheticPreviewApp({
    super.key,
    required this.snapshot,
    this.store,
    this.storageFailed = false,
    this.statistics = const [],
    this.dailyResults = const {},
  });
  final ScheduleSnapshot snapshot;
  final DisplayPreferencesStore? store;
  final bool storageFailed;
  final List<StatisticsEntry> statistics;
  final Map<String, DailyEvaluation> dailyResults;

  @override
  State<SyntheticPreviewApp> createState() => _SyntheticPreviewAppState();
}

final class _SyntheticPreviewAppState extends State<SyntheticPreviewApp> {
  late DisplayPreferences preferences;
  final messenger = GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    preferences = widget.store?.load() ?? const DisplayPreferences();
    if (widget.storageFailed) {
      WidgetsBinding.instance.addPostFrameCallback((_) => showSaveError());
    }
  }

  void showSaveError() {
    final context = messenger.currentContext;
    if (!mounted || context == null) return;
    final labels = AppLocalizations.of(context);
    messenger.currentState?.showSnackBar(
      SnackBar(content: Text(labels.preferencesSaveError)),
    );
  }

  void update(DisplayPreferences value) {
    setState(() => preferences = value);
    final store = widget.store;
    if (store != null) {
      store.save(value).catchError((Object _) {
        showSaveError();
      });
    }
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    scaffoldMessengerKey: messenger,
    locale: Locale(preferences.language),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    themeMode: preferences.theme,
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
    home: Builder(
      builder: (context) {
        final labels = AppLocalizations.of(context);
        return LocalPreviewShell(
          snapshot: widget.snapshot,
          statistics: widget.statistics,
          dailyResults: widget.dailyResults,
          action: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextButton(
                onPressed: () => update(
                  preferences.copyWith(
                    language: preferences.language == 'ar' ? 'en' : 'ar',
                  ),
                ),
                child: Text(
                  preferences.language == 'ar' ? 'English' : 'العربية',
                ),
              ),
              PopupMenuButton<ThemeMode>(
                tooltip: labels.theme,
                onSelected: (theme) =>
                    update(preferences.copyWith(theme: theme)),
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
