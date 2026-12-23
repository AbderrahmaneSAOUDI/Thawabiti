# Test map

| Scope | Check |
| --- | --- |
| Prompt versioning | Run [scripts/prompt_version_test.py](../scripts/prompt_version_test.py) from the repository root with `py -3 scripts/prompt_version_test.py -v` on Windows or `python3 scripts/prompt_version_test.py -v` on Fedora. Each test owns a temporary workspace. |
| Git commit versions | Run `python3 scripts/check_commit_version_test.py -v` and `python3 scripts/check_commit_version.py --history HEAD` in a complete checkout (Windows uses `py -3`). See [Git workflow](../.agents/rules/git-workflow.md#commit-message-format) for staged and published checks. |
| Setup in `app/` | Verify the tracked lockfile with `flutter pub get --enforce-lockfile`, then run `flutter gen-l10n`. Generated localization files are ignored. |
| Static analysis | `flutter analyze` and `dart format --output=none --set-exit-if-changed lib/main.dart lib/core/localization/locale_controller.dart lib/core/services/firebase_bootstrap.dart lib/core/time lib/features/daily_constants/models test/main_test.dart test/core/time test/features/daily_constants/models` |
| [Foundation tests](../app/test/main_test.dart) | `flutter test test/main_test.dart`, then `flutter test` and `flutter test --platform chrome`. Start under an English system locale, verify Arabic RTL and Material 3, switch to English LTR and back with Riverpod, reject an unsupported locale, check 3× text at 240 logical pixels wide and simulate an unavailable Android Firebase plugin. |
| Platform builds | `flutter build apk --debug` and `flutter build web`. See [IMP-01](#imp-01) and [IMP-02](#imp-02) for build evidence. Web is synthetic only. |
| Physical Android | Check `flutter devices` and `adb devices -l`. For acceptance, install the inspected APK on the Redmi Note 8 Pro. For development, use `flutter run -d DEVICE_ID` and also check enlarged Arabic text. |

Keep the phone and development machine connected during agent-run tests. Never turn off Wi-Fi or the hotspot, or enable airplane mode. Use app-scoped network simulation where available. Track physical offline checks separately and leave them pending when they cannot be performed without interrupting connectivity.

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

## IMP-02

The first boundary check starts a millisecond before Saturday midnight UTC+1. At midnight the preceding day and week must close. Replaying the earlier reading with the new checkpoint must flag a contradiction and keep both periods closed. A historical correction must preserve that boundary.

Run `dart test -p vm -p chrome test/core/time test/features/daily_constants/models` and `flutter test test/core/time test/features/daily_constants/models` from `app/`. The domain suite imports `package:test` directly. Its existing locked version 1.32.0 is now a direct development dependency. No package version or hosted hash changed.

| Test group | Specification and partial evidence | Still outside this check |
| --- | --- | --- |
| [Calendar](../app/test/core/time/logical_calendar_test.dart) | T01–T03, V02 · AC01. Midnight ±1 ms, Friday/Saturday, Gregorian leap and year boundaries, zones and original recurrence. | Device zone changes and applying criteria edits |
| [Recurrence](../app/test/core/time/mod_recurrence_test.dart) | S01, Q01, SDD-02-D · AC01 inputs. All seven bit positions, masks and quotas. | Scheduling, eligibility and quota outcomes |
| [Measurements](../app/test/features/daily_constants/models/mod_measurement_test.dart) | M01–M07, SDD-02-C · AC03/06. Exact integers, zero, unit labels, invalid targets, minute edges and impossible configurations. | Storage, input conversions and first-day opportunity |
| [Constant and history](../app/test/features/daily_constants/models/mod_daily_constant_test.dart) | D01–D03, S03, V01–V03, L01–L03 · AC03 prerequisites. Identity, version order, independent transitions and immutable history. | Database constraints and lifecycle workflows |
| [Records and excuses](../app/test/features/daily_constants/models/mod_daily_record_test.dart) | M01–M08, R01–R04, E02/04/05, T03/05 · AC03/06/13. False, zero, missing values, event times, independent confirmation and violation, historical facts with a closed period. | Save operations, idempotency, full evaluation and history resolution |
| [TimeGuard](../app/test/core/time/time_guard_test.dart) | T04–T06, A02 · AC13. Fixed clock, equality, rollback, recovery and absence. Output is one checkpoint with no generated obligations. | Durable checkpoint, visible warning, server and cross-device checks |

The proposed ceiling `9,007,199,254,740,991` round-tripped as an integer in both runtimes. The VM distinguished 2^53 from 2^53 + 1. Chrome with Dart2JS treated those two as equal. The domain rejects both, along with fractions, negatives, NaN and infinities. Conversion to int occurs only after validating an exact whole value. Future input code must preserve precision before passing a number to the domain. IMP-03 must verify the storage path independently.

### Previous Codex verification of 1.27.49+1 on 2026-12-22

- Fedora, Flutter 3.50.2, Dart 3.14.2 and Chrome 159. Lockfile enforcement, localization generation, formatting (22 files) and `flutter analyze` passed. All 21 imports across the 12 domain source files resolve to those same two source directories. Only SystemClock reads the system clock.
- All 37 domain tests passed on VM under both `TZ=Pacific/Kiritimati` and `TZ=America/Los_Angeles`, under Chrome with Dart2JS and in the focused Flutter run. Full `flutter test` and `flutter test --platform chrome` each passed 40/40 including the three IMP-01 tests. Chrome's test harness logged lifecycle, font manifest and developer extension warnings. The VM plugin-unavailable message was expected in the Firebase failure test.
- `flutter build apk --debug` passed with existing future support warnings for Gradle 9.3.1, AGP 9.1.1, Kotlin 2.4.10 and firebase_core's Kotlin plugin. Android Build Tools 36.0.0 confirmed package `com.saoudi.thawabiti`, version 1.27.49, build 1, minSdk 24, MainActivity, both localized names and a valid v2 signature. SHA-256 of `app/build/app/outputs/flutter-apk/app-debug.apk` was `9fa3ea5a98aab9dd4eea8a6f9d24094bc5a9f8cf76e2009a58587bf429ab2101`.
- `flutter build web` passed for synthetic preview, including its Wasm dry run. `build/web/version.json` reported 1.27.49 and build 1.

- Version helper tests passed 9/9, commit-version checker tests passed 4/4 and the full Git history audit passed.

### Owner verification on Redmi Note 8 Pro · Android 11

**2026-12-22 · PASSED 4/4**. The project owner performed and confirmed all four checks on `com.saoudi.thawabiti` Debug `1.27.49+1`, built from `2129aa853751f87abac7d4e5846e1faae093f2f8`.

The initial build ran without a phone attached. On 2026-12-22 the physical Redmi Note 8 Pro (API 30) was available over USB. The checks used the [IMP-02 build](https://github.com/AbderrahmaneSAOUDI/Thawabiti/commit/2129aa853751f87abac7d4e5846e1faae093f2f8) identified above.

- [x] Installed the existing Debug APK with `adb install -r` without clearing data. Android reported `com.saoudi.thawabiti`, version 1.27.49 and build 1. The installed APK matched the local SHA-256.
- [x] Cold launch returned `Status: ok`. MainActivity resumed, the process stayed alive and its crash log was empty during observation.
- [x] The phone screenshot showed «مرحبًا بك في ثوابتي» centered, in the correct Arabic right-to-left reading order without clipping.
- [x] The owner closed and successfully reopened the app in airplane mode with Wi-Fi disabled.

The earlier USB session ended during offline preparation with 3/4 checks recorded. The owner's confirmation resolves that blocker.

On 2026-12-23, a separate USB check verified the installed APK against the SHA-256 above. After force-stop, Android reported a cold start with MainActivity resumed. Airplane mode was on, Wi-Fi was off and Android reported no default network before and after launch. The screenshot showed the Arabic greeting again. This check preceded the owner's instruction to preserve connectivity. Wi-Fi and hotspot tethering were subsequently confirmed active with airplane mode off.

**IMP-02 — COMPLETED**. The phone checks covered the existing Android shell only. No production screen or database connects to the domain yet. These checks did not exercise domain models, TimeGuard, persistence or scheduling. ChatGPT separately reviewed and accepted the domain and logical-time implementation on GitHub within IMP-02 scope. AC01/03/06/13 remain partial. No AC01–AC28 criterion was closed. M1 remains open pending IMP-03.
