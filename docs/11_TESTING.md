# Test map

| Scope | Check |
| --- | --- |
| Prompt versioning | Run [scripts/prompt_version_test.py](../scripts/prompt_version_test.py) from the repository root with `py -3 scripts/prompt_version_test.py -v` on Windows or `python3 scripts/prompt_version_test.py -v` on Fedora. Each test owns a temporary workspace. |
| Setup in `app/` | Verify the tracked lockfile with `flutter pub get --enforce-lockfile`, then run `flutter gen-l10n`. Generated localization files are ignored. |
| Static analysis | `flutter analyze` and `dart format --output=none --set-exit-if-changed lib/main.dart lib/core/localization/locale_controller.dart lib/core/services/firebase_bootstrap.dart test/main_test.dart` |
| [Foundation tests](../app/test/main_test.dart) | `flutter test test/main_test.dart`, then `flutter test` and `flutter test --platform chrome`. Start under an English system locale, verify Arabic RTL and Material 3, switch to English LTR and back with Riverpod, reject an unsupported locale, check 3× text at 240 logical pixels wide and simulate an unavailable Android Firebase plugin. |
| Platform builds | `flutter build apk --debug` and `flutter build web`. Check current results in [Setup](../TODO/01_SETUP.md#imp-01). Web is synthetic only. |
| Physical Android | Check `flutter devices` and `adb devices -l`. For acceptance, install the inspected APK on the Redmi Note 8 Pro. For development, use `flutter run -d DEVICE_ID` and also check enlarged Arabic text. |

The [Balanced MVP acceptance checklist](03_DAILY_CONSTANTS.md#شروط-قبول-mvp)
and its [verification tasks](../TODO/03_CORE_FEATURES.md#08-التحقق-وقبول-mvp)
are planned, not passed. Use AC01–AC28 and the specification's worked examples
when adding executable checks. Add feature and migration test paths here as
those checks become available.

## IMP-01

On 2026-12-22 the project owner reported testing `com.saoudi.thawabiti` **1.27.42+1** on a physical Redmi Note 8 Pro running Android 11. All six checks passed.

1. Install the debug APK successfully.
2. Launch without a crash.
3. Confirm the greeting “مرحبًا بك في ثوابتي”.
4. Verify Arabic right-to-left direction.
5. Close and reopen the app successfully.
6. Launch in airplane mode.

The corrected **1.27.44+1** debug APK passed package, version, minimum SDK, launcher and localized resource inspection with `aapt dump badging`, `aapt dump xmltree` and `aapt2 dump resources`. Its v2 signature passed `apksigner verify --verbose`. Physical acceptance remains pending.

Repeat the six checks on the phone with Wi-Fi off during the airplane-mode check. Confirm the launcher displays **ثوابتي** for Arabic or **Thawabiti** for English according to the Android locale. Changing the Flutter session locale does not change the launcher. Record the exact tested version in [Setup](../TODO/01_SETUP.md#imp-01).

## Pending AC15 visual and localization checks

Follow [SDD-04-P](07_UI_DESIGN.md): Arabic RTL and English LTR × Light/Dark × Full/Reduced/Solid (12 combinations), plus System Theme. Verify translation completeness, directional layout, large text, contrast, no clipping, immediate switching, persistence, offline operation, unchanged domain data and real Android performance. These checks are planned, not passed.

## Cloud and recovery acceptance (planned)

Use the [stage-to-acceptance mapping](12_ROADMAP.md) and [AC01–AC28](03_DAILY_CONSTANTS.md#شروط-قبول-mvp). Firebase Local Emulator Suite for owner/denied UID, active/staging generation authorization, conflicts, idempotency, stale-operation protection and interrupted restore; synthetic data only. On the physical Redmi Note 8 Pro Android 11, verify local durability after initialization, two-device synchronization, explicit conflicts, encrypted file export/import, restoration, and UI. Verify quotas and Spark/no billing before setup; simulate quota exhaustion, do not activate billing. No tests executed in IMP-00; historical setup checks above are not MVP acceptance.
