import 'package:app/owner_uid_discovery.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('identity is displayed only after the user chooses the account', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(
      UidDiscoveryApp(
        discover: () async {
          calls++;
          return 'synthetic-uid';
        },
      ),
    );
    expect(find.text('synthetic-uid'), findsNothing);
    expect(calls, 0);
    await tester.tap(find.text('اختيار حساب Google'));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(find.text('synthetic-uid'), findsOneWidget);
    expect(find.text('المعرّف للمراجعة فقط، ولم يُعتمد بعد:'), findsOneWidget);
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('UID for review only; not yet approved:'), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('synthetic-uid'), findsNothing);
  });
  testWidgets('unavailable initialization cannot trigger sign-in', (
    tester,
  ) async {
    await tester.pumpWidget(const UidDiscoveryApp(discover: null));
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
  });
}
