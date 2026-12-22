# Code map

Android is the production target. Web is for synthetic preview only. In IMP-01, `main()` mounts a Riverpod `ProviderScope` before attempting optional Android initialization. The local UI never waits for Firebase. `ThawabitiApp` listens to the session locale and displays a centered Material 3 greeting.

[Daily Constants specification 4.0.0](03_DAILY_CONSTANTS.md) and [unified detailed design](17_DAILY_CONSTANTS_DETAILED_DESIGN.md) govern planned implementation. Future features will separate Flutter/Riverpod presentation, pure Dart domain and Drift/SQLite data access. SQLite is the immediate local source; Firestore Standard is the shared reference via TRSP v1, with owner authentication, a durable outbox, explicit conflicts and generation-aware backup/restore. Fixed UTC+1, virtual obligations, one daily record and on-demand derived results remain. Web is synthetic only. No production service or schema is connected.

| Repository path | Purpose |
| --- | --- |
| [AGENTS.md](../AGENTS.md) | Project constraints and starting point |
| [.agents/rules/](../.agents/rules/) | On-demand conventions for versions, names, Flutter, and local data |
| [.agents/skills/](../.agents/skills/) | Task procedures, one per directory |
| [scripts/prompt_version.py](../scripts/prompt_version.py) | Local version helper used by release preparation and a future Stop handler |
| [scripts/check_commit_version.py](../scripts/check_commit_version.py) | Read-only Git subject checks against the index, a commit or its history |
| [app/pubspec.yaml](../app/pubspec.yaml) | Flutter manifest and application version |
| [app/pubspec.lock](../app/pubspec.lock) | Tracked application dependency versions and hosted package hashes |
| [app/lib/main.dart](../app/lib/main.dart) | Composition root and localized placeholder |
| [app/lib/core/](../app/lib/core/) | Shared infrastructure and reserved directories |
| [app/lib/core/localization/](../app/lib/core/localization/) | `localeProvider`, `app_ar.arb` and `app_en.arb`. [l10n.yaml](../app/l10n.yaml) generates `generated/app_localizations.dart` and locale implementations locally. |
| [firebase_bootstrap.dart](../app/lib/core/services/firebase_bootstrap.dart) | Android-only Firebase Core initialization, disabled by default |
| [app/lib/features/](../app/lib/features/) | Placeholder feature structure (`dashboard`, `daily_constants`, `habits`, `smart_goals`, `capsules`, `progress`, `reflection`, `reports`, `settings`) |
| [app/lib/shared/](../app/lib/shared/) | Placeholder directories for shared widgets, models, and utils |
| [app/android/](../app/android/) | The manifest uses `@string/app_name`. Android selects `ثوابتي` from `values-ar` or `Thawabiti` from the default `values`, independently of the in-app Flutter locale. |
| [app/web/](../app/web/) | Technically configured Web platform files (not a standalone product target) |
| [docs/13_PROJECT_STRUCTURE.md](13_PROJECT_STRUCTURE.md) | Empty placeholder for future project structure documentation |

See the [test map](11_TESTING.md) for executable checks.

## IMP-01 dependencies and boundaries

- Commit the application lockfile. With the same Flutter SDK on Fedora and Windows 11, run `flutter pub get --enforce-lockfile` in `app/` to reproduce the resolution. Review and commit intentional resolution changes after `flutter pub get`. Keep build output, caches and generated localization files ignored.
- Flutter 3.50.2 enforces Android Gradle Plugin 9.1.1 and Kotlin plugin 2.4.10 as minimums. Both minimums are set in [settings.gradle.kts](../app/android/settings.gradle.kts). The existing Gradle wrapper and Android build number are unchanged. The owner selected `com.saoudi.thawabiti` for the Android application ID and namespace. This installs separately from the original `com.example.app` demo.
- The generated Web plugin registrant imports the SDK's `flutter_web_plugins`. Declaring it directly fixes the missing import with `firebase_core_web` 4.1.0. Registration does not configure a Firebase project.
- [flutter_riverpod](https://pub.dev/packages/flutter_riverpod/versions/3.4.2) 3.4.2 provides `NotifierProvider` without code generation. Only the locale is held in memory.
- [material_ui](https://pub.dev/packages/material_ui) was already the app's Material library. Replaced `any` with `^1.14.0` to keep the existing Material 3 implementation and its localization delegates. The Flutter SDK's `flutter_localizations` and [intl](https://pub.dev/packages/intl) 0.20.3 are direct dependencies for [gen-l10n](https://docs.flutter.dev/ui/internationalization).
- [firebase_core](https://pub.dev/packages/firebase_core/versions/5.1.0) is the only direct cloud dependency. Android can call `Firebase.initializeApp()` using native resources only when built with `THAWABITI_FIREBASE_CONFIGURED=true`. No such resources are supplied. Keep this flag off. [IMP-08A](../TODO/01_SETUP.md#imp-08a) owns the project rechecks, Firestore Standard creation and verification, Android registration, client configuration and initialization test. Web never requests Firebase initialization. A failed initialization returns false without exposing exception details.
- Drift/SQLite and migration tooling belong to IMP-03. Firebase Auth, Google Sign-In and Firestore client access are deferred to IMP-08A/B, with backup and restore in IMP-08C. No speculative domain or repository types are needed here.
- The [UI addendum](07_UI_DESIGN.md) assigns complete translations, settings, local preference persistence and Liquid Glass to IMP-09. Locale changes affect presentation only. User content stays untouched.
