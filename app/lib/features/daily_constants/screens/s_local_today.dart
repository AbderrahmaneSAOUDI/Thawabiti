import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../services/daily_constants_service.dart';
import 's_today_overview.dart';

/// Local facts only; the caller must enforce device initialization.
final class LocalToday extends StatefulWidget {
  const LocalToday({super.key, required this.service});
  final DailyConstantsService service;
  @override
  State<LocalToday> createState() => _LocalTodayState();
}

final class _LocalTodayState extends State<LocalToday> {
  late final facts = widget.service.todayFacts();
  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: facts,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Center(
          child: Text(AppLocalizations.of(context).storageUnavailable),
        );
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final result = snapshot.requireData;
      return TodayOverview(
        snapshot: result.snapshot,
        dailyResults: result.daily,
        weeklyResults: result.weekly,
      );
    },
  );
}
