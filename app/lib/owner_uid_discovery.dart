import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'core/localization/generated/app_localizations.dart';
import 'core/services/firebase_bootstrap.dart';
import 'features/auth/services/google_firebase_gateway.dart';
import 'features/auth/services/owner_auth_service.dart';

/// Explicit debug-only entry point. It never writes an approval or cloud data.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const requested = bool.fromEnvironment('THAWABITI_AUTH_DISCOVERY');
  final supported =
      kDebugMode &&
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android &&
      requested;
  final ready = supported && await initializeFirebase(configured: true);
  final service = OwnerAuthService(GoogleFirebaseGateway());
  runApp(UidDiscoveryApp(discover: ready ? service.discoverUid : null));
}

class UidDiscoveryApp extends StatefulWidget {
  const UidDiscoveryApp({super.key, required this.discover});
  final Future<String> Function()? discover;

  @override
  State<UidDiscoveryApp> createState() => _UidDiscoveryAppState();
}

class _UidDiscoveryAppState extends State<UidDiscoveryApp>
    with WidgetsBindingObserver {
  Locale locale = const Locale('ar');
  String? uid;
  bool busy = false;
  bool failed = false;
  int generation = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Hide a displayed identifier when the app goes to the background.
    if (state != AppLifecycleState.resumed && uid != null) {
      generation++;
      setState(() => uid = null);
    }
  }

  Future<void> discover() async {
    final run = widget.discover;
    if (run == null || busy) return;
    final attempt = ++generation;
    setState(() {
      busy = true;
      failed = false;
      uid = null;
    });
    try {
      final value = await run();
      if (mounted && generation == attempt) setState(() => uid = value);
    } catch (_) {
      if (mounted && generation == attempt) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ar = locale.languageCode == 'ar';
    return MaterialApp(
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        appBar: AppBar(
          title: Text(ar ? 'التحقق من الحساب' : 'Account verification'),
          actions: [
            TextButton(
              onPressed: () =>
                  setState(() => locale = Locale(ar ? 'en' : 'ar')),
              child: Text(ar ? 'English' : 'العربية'),
            ),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    ar
                        ? 'اختر حساب Google لعرض معرّف Firebase. لا يُعتمد الحساب تلقائيًا، وتنتهي الجلسة بعد العرض.'
                        : 'Choose a Google account to display its Firebase UID. The account is not approved automatically and the session ends after discovery.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: busy || widget.discover == null
                        ? null
                        : discover,
                    child: Text(
                      busy
                          ? (ar ? 'جارٍ التحقق…' : 'Checking…')
                          : (ar
                                ? 'اختيار حساب Google'
                                : 'Choose Google account'),
                    ),
                  ),
                  if (widget.discover == null || failed)
                    Padding(
                      padding: const EdgeInsets.only(top: 20),
                      child: Text(
                        ar
                            ? 'تعذر التحقق. حاول مجددًا عند توفر الاتصال.'
                            : 'Could not verify. Try again when connected.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  if (uid != null) ...[
                    const SizedBox(height: 24),
                    Text(
                      ar
                          ? 'المعرّف للمراجعة فقط، ولم يُعتمد بعد:'
                          : 'UID for review only; not yet approved:',
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      uid!,
                      textDirection: TextDirection.ltr,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
