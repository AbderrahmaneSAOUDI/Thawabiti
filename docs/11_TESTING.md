# Test map

| Scope | Check |
| --- | --- |
| Prompt versioning | Run [scripts/prompt_version_test.py](../scripts/prompt_version_test.py) from the repository root with `py -3 scripts/prompt_version_test.py -v` on Windows or `python3 scripts/prompt_version_test.py -v` on Fedora. Each test owns a temporary workspace. |
| Setup in `app/` | `flutter pub get` then `flutter gen-l10n`. The generated files are ignored. |
| Static analysis | `flutter analyze` and `dart format --output=none --set-exit-if-changed lib/main.dart lib/core/localization/locale_controller.dart lib/core/services/firebase_bootstrap.dart test/main_test.dart` |
| [Foundation tests](../app/test/main_test.dart) | `flutter test test/main_test.dart`, then `flutter test` and `flutter test --platform chrome`. Start under an English system locale, verify Arabic RTL and Material 3, switch to English LTR and back with Riverpod, reject an unsupported locale, check 3× text at 240 logical pixels wide and simulate an unavailable Android Firebase plugin. |
| Platform builds | `flutter build apk --debug` and `flutter build web`. Check current results in [Setup](../TODO/01_SETUP.md#imp-01). Web is synthetic only. |
| Physical Android | `flutter devices` then `flutter run -d DEVICE_ID`. Verify the Arabic greeting with enlarged text and airplane mode on the Redmi Note 8 Pro. The previous Hello World launch predates IMP-01. |

The [Balanced MVP acceptance checklist](03_DAILY_CONSTANTS.md#شروط-قبول-mvp)
and its [verification tasks](../TODO/03_CORE_FEATURES.md#08-التحقق-وقبول-mvp)
are planned, not passed. Use AC01–AC28 and the specification's worked examples
when adding executable checks. Add feature and migration test paths here as
those checks become available.

## Pending AC15 visual and localization checks

Follow [SDD-04-P](07_UI_DESIGN.md): Arabic RTL and English LTR × Light/Dark × Full/Reduced/Solid (12 combinations), plus System Theme. Verify translation completeness, directional layout, large text, contrast, no clipping, immediate switching, persistence, offline operation, unchanged domain data and real Android performance. These checks are planned, not passed.

## Cloud and recovery acceptance (planned)

Use the [stage-to-acceptance mapping](12_ROADMAP.md) and [AC01–AC28](03_DAILY_CONSTANTS.md#شروط-قبول-mvp). Firebase Local Emulator Suite for owner/denied UID, active/staging generation authorization, conflicts, idempotency, stale-operation protection and interrupted restore; synthetic data only. On the physical Redmi Note 8 Pro Android 11, verify local durability after initialization, two-device synchronization, explicit conflicts, encrypted file export/import, restoration, and UI. Verify quotas and Spark/no billing before setup; simulate quota exhaustion, do not activate billing. No tests executed in IMP-00; historical setup checks above are not MVP acceptance.
