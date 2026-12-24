import 'package:app/core/database/local_database.dart';
import 'package:app/core/database/local_outbox.dart';
import 'package:app/core/localization/generated/app_localizations.dart';
import 'package:app/features/daily_constants/repositories/daily_constants_repository.dart';
import 'package:app/features/daily_constants/screens/s_local_today.dart';
import 'package:app/features/daily_constants/services/daily_constants_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../repositories/fixtures.dart';

void main() {
  testWidgets('today reads stored facts without treating absence as zero', (
    tester,
  ) async {
    final db = await LocalDatabase.open(NativeDatabase.memory());
    final repository = DailyConstantsRepository(db);
    await repository.insertConstant(fixture(), LocalOperation('create'));
    final service = DailyConstantsService(repository, TestClock(now));
    Widget screen(Key key) => MaterialApp(
      locale: const Locale('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Scaffold(
        body: LocalToday(key: key, service: service),
      ),
    );
    await tester.pumpWidget(screen(const ValueKey(1)));
    await tester.pumpAndSettle();
    expect(find.textContaining('Pending'), findsOneWidget);
    expect(find.textContaining('Actual / target'), findsNothing);
    await service.setDailyValue(
      operationId: 'set',
      id: id,
      date: date,
      value: 2,
      unit: 'صفحة',
    );
    await tester.pumpWidget(screen(const ValueKey(2)));
    await tester.pumpAndSettle();
    expect(find.textContaining('Completed provisionally'), findsOneWidget);
    expect(find.textContaining('Actual / target: 2 / 1'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await db.close();
  });
}
