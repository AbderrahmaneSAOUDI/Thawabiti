import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'core/localization/generated/app_localizations.dart';
import 'core/time/logical_calendar.dart';
import 'core/time/mod_recurrence.dart';
import 'core/time/time_guard.dart';
import 'features/daily_constants/models/mod_criteria_version.dart';
import 'features/daily_constants/models/mod_daily_constant.dart';
import 'features/daily_constants/models/mod_measurement.dart';
import 'features/daily_constants/screens/s_local_preview_shell.dart';
import 'features/daily_constants/services/schedule_resolver.dart';

/// Synthetic Web-only preview. No SQLite, Firebase or user data is opened.
void main() {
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
  runApp(
    SyntheticPreviewApp(
      snapshot: ScheduleSnapshot(time, {
        id: ScheduleResolver(sample, [], time),
      }),
    ),
  );
}

final class SyntheticPreviewApp extends StatefulWidget {
  const SyntheticPreviewApp({super.key, required this.snapshot});
  final ScheduleSnapshot snapshot;

  @override
  State<SyntheticPreviewApp> createState() => _SyntheticPreviewAppState();
}

final class _SyntheticPreviewAppState extends State<SyntheticPreviewApp> {
  Locale locale = const Locale('ar');

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: ThemeData(
      useMaterial3: true,
      colorSchemeSeed: const Color(0xFF047857),
    ),
    home: LocalPreviewShell(
      snapshot: widget.snapshot,
      action: TextButton(
        onPressed: () => setState(
          () => locale = Locale(locale.languageCode == 'ar' ? 'en' : 'ar'),
        ),
        child: Text(locale.languageCode == 'ar' ? 'English' : 'العربية'),
      ),
    ),
  );
}
