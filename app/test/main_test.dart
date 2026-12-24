import 'package:app/core/localization/locale_controller.dart';
import 'package:app/core/services/firebase_bootstrap.dart';
import 'package:app/main.dart' as app;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('starts in Arabic without Firebase and switches in place', (
    tester,
  ) async {
    tester.platformDispatcher.localeTestValue = const Locale('en');
    addTearDown(tester.platformDispatcher.clearLocaleTestValue);
    app.main();
    await tester.pumpAndSettle();

    final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(
      materialApp.supportedLocales,
      unorderedEquals(const [Locale('ar'), Locale('en')]),
    );
    final arabic = find.text('مرحبًا بك في ثوابتي');
    final context = tester.element(arabic);
    expect(Theme.of(context).useMaterial3, isTrue);
    expect(Directionality.of(context), TextDirection.rtl);
    expect(
      tester.getCenter(arabic).dx,
      tester.getCenter(find.byType(Scaffold)).dx,
    );

    final container = ProviderScope.containerOf(context, listen: false);
    final controller = container.read(localeProvider.notifier);
    controller.select(const Locale('en'));
    await tester.pumpAndSettle();

    final english = find.text('Welcome to Thawabiti');
    expect(Directionality.of(tester.element(english)), TextDirection.ltr);
    expect(arabic, findsNothing);
    expect(() => controller.select(const Locale('fr')), throwsArgumentError);
    expect(container.read(localeProvider), const Locale('en'));
    controller.select(const Locale('ar'));
    await tester.pumpAndSettle();
    expect(arabic, findsOneWidget);
  });

  testWidgets('shows the installed version alongside the greeting', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          app.appVersionProvider.overrideWith((ref) async => '4.5.6'),
        ],
        child: const app.ThawabitiApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('مرحبًا بك في ثوابتي'), findsOneWidget);
    expect(find.text('v4.5.6'), findsOneWidget);
    final context = tester.element(find.text('مرحبًا بك في ثوابتي'));
    ProviderScope.containerOf(
      context,
      listen: false,
    ).read(localeProvider.notifier).select(const Locale('en'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to Thawabiti'), findsOneWidget);
    expect(find.text('v4.5.6'), findsOneWidget);
  });

  testWidgets('Arabic wraps on a narrow display with large text', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(240, 480);
    tester.platformDispatcher.textScaleFactorTestValue = 3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    app.main();
    await tester.pumpAndSettle();
    final label = tester.getRect(find.text('مرحبًا بك في ثوابتي'));
    expect(label.height, greaterThan(60));
    expect(label.intersect(tester.getRect(find.byType(Scaffold))), label);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'unavailable Android Firebase plugin leaves the app usable',
    (tester) async {
      expect(await initializeFirebase(), isFalse);
      expect(
        await tester.runAsync(() => initializeFirebase(configured: true)),
        isFalse,
      );
      app.main();
      await tester.pumpAndSettle();
      expect(find.text('مرحبًا بك في ثوابتي'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
    variant: const TargetPlatformVariant(<TargetPlatform>{
      TargetPlatform.android,
    }),
  );
}
