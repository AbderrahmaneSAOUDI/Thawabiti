import 'dart:io';

import 'package:app/core/database/local_database.dart';
import 'package:app/core/localization/generated/app_localizations.dart';
import 'package:app/core/time/clock.dart';
import 'package:app/features/daily_constants/repositories/daily_constants_repository.dart';
import 'package:app/features/daily_constants/screens/s_constants_management.dart';
import 'package:app/features/daily_constants/services/daily_constants_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Android creates a constant and reopens its SQLite data', (
    tester,
  ) async {
    final support = await getApplicationSupportDirectory();
    final sandbox = await support.createTemp('constants-ui-test-');
    addTearDown(() => sandbox.delete(recursive: true));
    final file = File('${sandbox.path}/synthetic.sqlite');
    Future<LocalDatabase> open() =>
        LocalDatabase.open(NativeDatabase.createInBackground(file));
    var db = await open();
    final service = DailyConstantsService(
      DailyConstantsRepository(db),
      const SystemClock(),
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ConstantsManagement(service: service),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('إضافة ثابت'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'ثابت تجريبي');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    for (
      var attempt = 0;
      attempt < 50 && find.text('ثابت تجريبي').evaluate().isEmpty;
      attempt++
    ) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('ثابت تجريبي'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await db.close();
    db = await open();
    final constants = await DailyConstantsRepository(db).constants();
    expect(constants.single.name, 'ثابت تجريبي');
    final operations = await db.select(db.syncOutbox).get();
    expect(
      operations.where(
        (op) =>
            op.entityType == 'daily_constants' && op.operationType == 'create',
      ),
      hasLength(1),
    );
    await db.close();
  });
}
