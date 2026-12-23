import 'package:app/features/daily_constants/models/mod_daily_record.dart';
import 'package:app/features/daily_constants/services/statistics.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  StatisticalObligation o(
    StreakUnit unit,
    ObligationStatus? status, {
    bool finalResult = true,
  }) => StatisticalObligation(unit: unit, status: status, isFinal: finalResult);
  test(
    'counts only final outcomes, keeps neutral results and separates segments',
    () {
      final stats = deriveConstantStatistics([
        o(StreakUnit.day, ObligationStatus.completed),
        o(StreakUnit.day, ObligationStatus.excused),
        o(StreakUnit.day, ObligationStatus.completed),
        o(StreakUnit.week, null),
        o(StreakUnit.week, ObligationStatus.completed),
        o(StreakUnit.day, ObligationStatus.completed),
        o(StreakUnit.day, ObligationStatus.missed, finalResult: false),
      ], currentUnit: StreakUnit.day);
      expect(stats.completed, 4);
      expect(stats.missed, 0);
      expect(stats.rate, 100);
      expect(stats.currentStreak, 1);
      expect(stats.longestDaily, 2);
      expect(stats.longestWeekly, 1);
    },
  );
  test(
    'overall rate weights constants equally and excludes no-data constants',
    () {
      final a = deriveConstantStatistics([
        o(StreakUnit.day, ObligationStatus.completed),
      ], currentUnit: StreakUnit.day);
      final b = deriveConstantStatistics([
        o(StreakUnit.day, ObligationStatus.missed),
        o(StreakUnit.day, ObligationStatus.missed),
        o(StreakUnit.day, ObligationStatus.completed),
      ], currentUnit: StreakUnit.day);
      final empty = deriveConstantStatistics([], currentUnit: StreakUnit.week);
      final total = deriveOverallStatistics([a, b, empty]);
      expect(total.includedConstants, 2);
      expect(total.rate, closeTo((100 + 100 / 3) / 2, 1e-12));
      expect(empty.rate, isNull);
    },
  );
  test('empty and neutral histories have no rate or streak', () {
    final result = deriveConstantStatistics([
      o(StreakUnit.day, ObligationStatus.excused),
      o(StreakUnit.day, null),
      o(StreakUnit.day, ObligationStatus.completed, finalResult: false),
    ], currentUnit: StreakUnit.day);
    expect(result.rate, isNull);
    expect(result.currentStreak, 0);
    expect(deriveOverallStatistics([result]).rate, isNull);
    expect(deriveOverallStatistics([result]).includedConstants, 0);
  });
  test('returning to an earlier unit starts a new streak segment', () {
    final result = deriveConstantStatistics([
      o(StreakUnit.day, ObligationStatus.completed),
      o(StreakUnit.day, ObligationStatus.completed),
      o(StreakUnit.week, ObligationStatus.excused),
      o(StreakUnit.day, ObligationStatus.completed),
    ], currentUnit: StreakUnit.day);
    expect(result.currentStreak, 1);
    expect(result.longestDaily, 2);
    expect(result.longestWeekly, 0);
  });
}
