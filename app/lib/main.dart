import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/localization/generated/app_localizations.dart';
import 'core/localization/locale_controller.dart';
import 'core/services/firebase_bootstrap.dart';
import 'features/daily_constants/repositories/repository_provider.dart';

void main() {
  runApp(const ProviderScope(child: ThawabitiApp()));
  unawaited(initializeFirebase());
}

class ThawabitiApp extends ConsumerWidget {
  const ThawabitiApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storage = ref.watch(scheduleProvider);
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
            builder: (context) {
              final labels = AppLocalizations.of(context);
              return storage.when(
                skipLoadingOnRefresh: false,
                loading: () =>
                    Text(labels.openingStorage, textAlign: TextAlign.center),
                error: (_, _) => Text(
                  labels.storageUnavailable,
                  textAlign: TextAlign.center,
                ),
                data: (snapshot) => Text(
                  snapshot?.time.hasContradiction == true
                      ? labels.clockWarning
                      : labels.welcome,
                  textAlign: TextAlign.center,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
