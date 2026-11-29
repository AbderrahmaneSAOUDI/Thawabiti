# Test map

| Scope | Check |
| --- | --- |
| Prompt versioning | Run [scripts/prompt_version_test.py](../scripts/prompt_version_test.py) from the repository root with `py -3 scripts/prompt_version_test.py -v` on Windows or `python3 scripts/prompt_version_test.py -v` on Fedora. Each test owns a temporary workspace. |
| Flutter static analysis | Run `flutter analyze` from `app/` (verified with 0 issues). |
| Flutter builds | Run `flutter build web` and `flutter build apk --debug` from `app/` (both verified). |
| Flutter tests & placeholder paths | [app/test/](../app/test/) and [app/integration_test/](../app/integration_test/) contain placeholder directories (`core/`, `features/`, `shared/`) without empty `*_test.dart` files; the default counter sample test was removed, and a temporary widget test verified centered `Hello World` rendering. |
| Physical Android device | Follow [verify-changes](../.agents/skills/verify-changes/SKILL.md) for Arabic RTL, large text, and offline persistence checks once a physical Android device is connected and features are implemented. |

The [Balanced MVP acceptance checklist](03_DAILY_CONSTANTS.md#شروط-قبول-mvp)
and its [verification tasks](../TODO/03_CORE_FEATURES.md#08-التحقق-وقبول-mvp)
are pending. Use the specification's worked examples and open design scenarios
when adding executable checks. Add feature and migration test paths here as
those checks become available.
