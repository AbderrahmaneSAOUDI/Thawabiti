import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/localization/generated/app_localizations.dart';
import 'core/localization/locale_controller.dart';
import 'core/services/firebase_bootstrap.dart';

void main() {
  runApp(const ProviderScope(child: ThawabitiApp()));
  unawaited(initializeFirebase());
}

class ThawabitiApp extends ConsumerWidget {
  const ThawabitiApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true),
      locale: ref.watch(localeProvider),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      home: Scaffold(
        body: Center(
          child: Builder(
            builder: (context) => Text(
              AppLocalizations.of(context).welcome,
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}
