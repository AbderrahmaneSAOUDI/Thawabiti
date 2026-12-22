# Test map

| Scope | Check |
| --- | --- |
| Prompt versioning | Run [scripts/prompt_version_test.py](../scripts/prompt_version_test.py) from the repository root with `py -3 scripts/prompt_version_test.py -v` on Windows or `python3 scripts/prompt_version_test.py -v` on Fedora. Each test owns a temporary workspace. |
| Git commit versions | Run `python3 scripts/check_commit_version_test.py -v` and `python3 scripts/check_commit_version.py --history HEAD` in a complete checkout (Windows uses `py -3`). See [Git workflow](../.agents/rules/git-workflow.md#commit-message-format) for staged and published checks. |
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

**COMPLETED — owner acceptance PASSED 7/7.** On 2026-12-22 the project owner tested the **1.27.44+1** Debug APK (`com.saoudi.thawabiti`) on a physical Redmi Note 8 Pro running Android 11. The original build commit `412ba58db4417dbc3a9d5f633bdfeed34a58bb30` and [v1.27.44 on main](https://github.com/AbderrahmaneSAOUDI/Thawabiti/commit/0f8cc10bac3c8004d2ea605b680271640d8d1acc) have identical files.

- [x] Installed the corrected APK successfully.
- [x] Launched the app without a crash.
- [x] Confirmed the Arabic greeting «مرحبًا بك في ثوابتي».
- [x] Verified Arabic right-to-left (RTL) direction.
- [x] Closed and reopened the app successfully.
- [x] Launched in airplane mode with Wi-Fi disabled.
- [x] Confirmed that the launcher name matched the Android system language. The Arabic resource is **ثوابتي** and the English default is **Thawabiti**. The Flutter session locale is independent.

The owner's earlier **1.27.42+1** result on the same phone remains **6/6** for installation, launch, Arabic greeting, RTL, reopening and airplane-mode launch.

Codex previously ran [automated checks and builds](../TODO/99_COMPLETED.md#imp-01-final) for 1.27.44+1. The APK passed package, version, minimum SDK, launcher and localized resource inspection with `aapt dump badging`, `aapt dump xmltree` and `aapt2 dump resources`. Its v2 signature passed `apksigner verify --verbose`.

The [closure record](../TODO/99_COMPLETED.md#imp-01-closure) also documents ChatGPT's independent GitHub review. The administrative version 1.27.45+1 was neither built nor tested on the phone.

## Pending AC15 visual and localization checks

Follow [SDD-04-P](07_UI_DESIGN.md): Arabic RTL and English LTR × Light/Dark × Full/Reduced/Solid (12 combinations), plus System Theme. Verify translation completeness, directional layout, large text, contrast, no clipping, immediate switching, persistence, offline operation, unchanged domain data and real Android performance. These checks are planned, not passed.

## Cloud and recovery acceptance (planned)

Use the [stage-to-acceptance mapping](12_ROADMAP.md) and [AC01–AC28](03_DAILY_CONSTANTS.md#شروط-قبول-mvp). Firebase Local Emulator Suite for owner/denied UID, active/staging generation authorization, conflicts, idempotency, stale-operation protection and interrupted restore; synthetic data only. On the physical Redmi Note 8 Pro Android 11, verify local durability after initialization, two-device synchronization, explicit conflicts, encrypted file export/import, restoration, and UI. Verify quotas and Spark/no billing before setup; simulate quota exhaustion, do not activate billing. No tests executed in IMP-00; historical setup checks above are not MVP acceptance.
