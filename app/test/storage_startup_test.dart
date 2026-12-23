import 'dart:async';

import 'package:app/features/daily_constants/repositories/daily_constants_repository.dart';
import 'package:app/features/daily_constants/repositories/repository_provider.dart';
import 'package:app/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'opening and failed storage never show ready or raw diagnostics',
    (tester) async {
      final opening = Completer<DailyConstantsRepository?>();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [repositoryProvider.overrideWith((_) => opening.future)],
          child: const ThawabitiApp(),
        ),
      );
      expect(find.text('جارٍ فتح التخزين المحلي…'), findsOneWidget);
      expect(find.text('مرحبًا بك في ثوابتي'), findsNothing);
      opening.completeError(Exception('sensitive synthetic data'));
      await tester.pumpAndSettle();
      expect(find.textContaining('تعذّر فتح التخزين المحلي'), findsOneWidget);
      expect(find.textContaining('sensitive'), findsNothing);
      expect(find.text('مرحبًا بك في ثوابتي'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
