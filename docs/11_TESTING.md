# Test map

| Scope | Check |
| --- | --- |
| Prompt versioning | Run [scripts/prompt_version_test.py](../scripts/prompt_version_test.py) from the repository root with `py -3 scripts/prompt_version_test.py -v` on Windows or `python3 scripts/prompt_version_test.py -v` on Fedora. Each test owns a temporary workspace. |
| Flutter static analysis | Run `flutter analyze` from `app/`. It reported no issues on Fedora and Windows 11. |
| Flutter builds | Run `flutter build web` and `flutter build apk --debug` from `app/`. Both builds were verified on Fedora. The Android debug APK build was also verified on Windows 11. |
| Flutter tests & placeholder paths | [app/test/](../app/test/) and [app/integration_test/](../app/integration_test/) contain placeholder directories (`core/`, `features/`, `shared/`) without empty `*_test.dart` files; the default counter sample test was removed, and a temporary widget test verified centered `Hello World` rendering. |
| Physical Android device | Track the `Hello World` launch check in [Setup](../TODO/01_SETUP.md). For future feature tests, follow [verify-changes](../.agents/skills/verify-changes/SKILL.md) for Arabic RTL, large text, and offline persistence. |

The [Balanced MVP acceptance checklist](03_DAILY_CONSTANTS.md#شروط-قبول-mvp)
and its [verification tasks](../TODO/03_CORE_FEATURES.md#08-التحقق-وقبول-mvp)
are planned, not passed. Use AC01–AC28 and the specification's worked examples
when adding executable checks. Add feature and migration test paths here as
those checks become available.

## Pending AC15 visual and localization checks

Follow [SDD-04-P](07_UI_DESIGN.md): Arabic RTL and English LTR × Light/Dark × Full/Reduced/Solid (12 combinations), plus System Theme. Verify translation completeness, directional layout, large text, contrast, no clipping, immediate switching, persistence, offline operation, unchanged domain data and real Android performance. These checks are planned, not passed.

## Cloud and recovery acceptance (planned)

Use the [stage-to-acceptance mapping](12_ROADMAP.md) and [AC01–AC28](03_DAILY_CONSTANTS.md#شروط-قبول-mvp). Firebase Local Emulator Suite for owner/denied UID, active/staging generation authorization, conflicts, idempotency, stale-operation protection and interrupted restore; synthetic data only. On the physical Redmi Note 8 Pro Android 11, verify local durability after initialization, two-device synchronization, explicit conflicts, encrypted file export/import, restoration, and UI. Verify quotas and Spark/no billing before setup; simulate quota exhaustion, do not activate billing. No tests executed in IMP-00; historical setup checks above are not MVP acceptance.
