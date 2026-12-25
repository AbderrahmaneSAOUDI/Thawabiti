import 'dart:io';

import 'package:app/core/database/local_database.dart';
import 'package:app/core/database/local_outbox.dart';
import 'package:app/core/localization/generated/app_localizations.dart';
import 'package:app/features/daily_constants/repositories/daily_constants_repository.dart';
import 'package:app/features/daily_constants/screens/s_local_workspace.dart';
import 'package:app/features/daily_constants/services/daily_constants_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../test/features/daily_constants/repositories/fixtures.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'isolated Android workspace records and restores synthetic facts',
    (tester) async {
      final root = await getApplicationSupportDirectory();
      final directory = await root.createTemp('workspace-synthetic-');
      addTearDown(() => directory.delete(recursive: true));
      final file = File('${directory.path}/synthetic.sqlite');
      Future<LocalDatabase> open() =>
          LocalDatabase.open(NativeDatabase.createInBackground(file));
      var db = await open();
      var repository = DailyConstantsRepository(db);
      await repository.insertConstant(fixture(), LocalOperation('fixture'));
      var service = DailyConstantsService(repository, TestClock(now));
      Widget app() => MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: LocalWorkspace(service: service),
      );
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await tester.tap(find.text('قراءة تجريبية'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '3');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Actual / target: 3 / 1'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await db.close();
      db = await open();
      repository = DailyConstantsRepository(db);
      service = DailyConstantsService(repository, TestClock(now));
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(find.textContaining('Actual / target: 3 / 1'), findsOneWidget);
      await tester.tap(find.text('History').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('Actual: 3'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await db.close();
    },
  );
}
