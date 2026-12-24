import 'package:app/core/localization/generated/app_localizations.dart';
import 'package:app/features/daily_constants/screens/s_statistics_overview.dart';
import 'package:app/features/daily_constants/services/statistics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget screen(List<StatisticsEntry> entries, Locale locale) => MaterialApp(
  locale: locale,
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  home: Scaffold(body: StatisticsOverview(entries: entries)),
);

void main() {
  testWidgets('empty statistics show no result rather than zero percent', (
    tester,
  ) async {
    await tester.pumpWidget(screen([], const Locale('en')));
    expect(
      find.text('No results calculated yet\nConstants included: 0'),
      findsOneWidget,
    );
    expect(find.text('No constants to show statistics for.'), findsOneWidget);
    expect(find.text('0%'), findsNothing);
  });

  testWidgets('shows derived rates and both kinds of streaks', (tester) async {
    const first = ConstantStatistics(
      completed: 3,
      missed: 1,
      currentUnit: StreakUnit.day,
      currentStreak: 2,
      longestDaily: 3,
      longestWeekly: 1,
    );
    const second = ConstantStatistics(
      completed: 0,
      missed: 1,
      currentUnit: StreakUnit.week,
      currentStreak: 0,
      longestDaily: 0,
      longestWeekly: 2,
    );
    const noResults = ConstantStatistics(
      completed: 0,
      missed: 0,
      currentUnit: StreakUnit.day,
      currentStreak: 0,
      longestDaily: 0,
      longestWeekly: 0,
    );
    await tester.pumpWidget(
      screen([
        const StatisticsEntry('Reading', first),
        const StatisticsEntry('Exercise', second),
        const StatisticsEntry('Waiting', noResults),
      ], const Locale('en')),
    );
    expect(find.text('37.5%\nConstants included: 2'), findsOneWidget);
    expect(find.text('Completion rate: 75%'), findsOneWidget);
    expect(find.text('Current streak: 2 days'), findsOneWidget);
    expect(find.text('Longest weekly streak: 1'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Completion rate: No results calculated yet'),
      250,
    );
    expect(
      find.text('Completion rate: No results calculated yet'),
      findsOneWidget,
    );
    expect(find.text('Completion rate: 0%'), findsOneWidget);
  });

  testWidgets('Arabic uses RTL without translating a personal name', (
    tester,
  ) async {
    const stats = ConstantStatistics(
      completed: 1,
      missed: 0,
      currentUnit: StreakUnit.week,
      currentStreak: 1,
      longestDaily: 0,
      longestWeekly: 1,
    );
    await tester.pumpWidget(
      screen([const StatisticsEntry('Reading', stats)], const Locale('ar')),
    );
    expect(find.text('Reading'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('Reading'))),
      TextDirection.rtl,
    );
    expect(find.text('المعدل العام'), findsOneWidget);
  });
}
