# Test map

| Scope | Check |
| --- | --- |
| Prompt versioning | Run [scripts/prompt_version_test.py](../scripts/prompt_version_test.py) from the repository root with `py -3 scripts/prompt_version_test.py -v` on Windows or `python3 scripts/prompt_version_test.py -v` on Fedora. Each test owns a temporary workspace. |
| Git commit versions | Run `python3 scripts/check_commit_version_test.py -v` and `python3 scripts/check_commit_version.py --history HEAD` in a complete checkout (Windows uses `py -3`). See [Git workflow](../.agents/rules/git-workflow.md#commit-message-format) for staged and published checks. |
| Portable agents kit | Run `python3 agents/test_kit.py` for archive parity, clean and repeated installation, conflict protection and isolated CLI checks. |
| Gemini CLI | Run `python3 -m unittest discover -s scripts -p gemini_usage_test.py` for synthetic JSONL and Fedora hook checks. In a trusted CLI workspace verify the shared skill and startup context. No automatic Antigravity Stop hook. |
| Codex retrieval and metrics | `python3 -m unittest discover -s scripts -p context_test.py` verifies clipping, priority, project filtering and cumulative counters on synthetic records. |
| Codex helpers | `python3 scripts/agent_tools_test.py` checks the [brief runner](../scripts/brief.py) and startup snapshot. For verbose checks see [efficient-checks](../.agents/skills/efficient-checks/SKILL.md). |
| Setup in `app/` | Verify the tracked lockfile with `flutter pub get --enforce-lockfile`, then run `flutter gen-l10n` and `dart run build_runner build`. Generated localization and Drift files are ignored. |
| Static analysis | `flutter analyze` and `dart format --output=none --set-exit-if-changed lib/main.dart lib/core/localization/locale_controller.dart lib/core/services/firebase_bootstrap.dart lib/core/time lib/features/daily_constants/models test/main_test.dart test/core/time test/features/daily_constants/models` |
| [Foundation tests](../app/test/main_test.dart) | `flutter test test/main_test.dart`, then `flutter test` and `flutter test --platform chrome`. Start under an English system locale, verify Arabic RTL and Material 3, switch to English LTR and back with Riverpod, reject an unsupported locale, check 3× text at 240 logical pixels wide and simulate an unavailable Android Firebase plugin. |
| Platform builds | `flutter build apk --debug` and `flutter build web`. See [IMP-01](#imp-01), [IMP-02](#imp-02), [IMP-03](#imp-03) and [IMP-04](#imp-04) for build evidence. Web is synthetic only. |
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
| [Local today](../app/test/features/daily_constants/screens/local_today_test.dart) | SQLite-backed pending and recorded result; absence remains distinct from zero. Boolean UI saves, refreshes and preserves input on failure; Count, Duration and Quantity totals reject negative input and persist Arabic digits. Abstinence violation and correction remain pending rather than completed before closure; Time accepts an explicit logical time and rejects future events; exact Arabic-decimal unit conversion and increment/decrement of a saved quantity are exercised. Production Android entry remains pending. |
| [Local workspace](../app/test/features/daily_constants/screens/local_workspace_test.dart) | Synthetic SQLite navigation, historical final abstinence confirmation, an excuse with completion priority, preservation of its existing reason during editing, derived statistics, and read-only closed history on clock rollback. Production setup and phone acceptance remain pending. |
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

## IMP-03

### Reproduction on Fedora — 2026-12-23

Flutter 3.50.2, Dart 3.14.2, Chrome 159. The starting commit `cc958c944f096cb01fc8c2e0112b22771e48d2ce` passed analysis and 40/40 Flutter VM tests. From `app/`, run the setup above and the following checks. Explicitly exclude generated code from formatting.

```bash
flutter pub get --enforce-lockfile
flutter gen-l10n
dart run build_runner build
dart format --output=none --set-exit-if-changed lib/main.dart lib/core/localization/locale_controller.dart lib/core/services/firebase_bootstrap.dart lib/core/time lib/core/database/{local_database,local_outbox,open_native,open_preview}.dart lib/features/daily_constants/{models,repositories} test integration_test
flutter analyze
TZ=Pacific/Kiritimati dart test -p vm test/core/time test/features/daily_constants/models
TZ=America/Los_Angeles dart test -p vm test/core/time test/features/daily_constants/models
dart test -p chrome test/core/time test/features/daily_constants/models
flutter test test/core/time test/features/daily_constants/models
flutter test test/core/database test/features/daily_constants/repositories
flutter test
flutter test --platform chrome
```

| Check | Evidence |
|---|---|
| Resolution and generation | `flutter pub get` and lock enforcement passed. 44 new locked packages, including native tooling, code generation and the SDK integration test runner. No existing locked version changed. 15 newer packages outside current constraints. Localization and Drift generation passed. Repeating generation produced no changes. |
| Quality | Formatting passed for 40 files. Analysis found no issues. |
| Domain | 37/37 in each VM time zone, 37/37 on Dart Chrome, 37/37 in the focused Flutter run. |
| [Open and schema](../app/test/core/database/local_database_test.dart) | 11/11. Real SQLite, including temporary files and a background connection. Verified STRICT column shapes, PKs, FK ownership, index order, FULL sync and the singleton. SQLite commit rejection left no application tables and user_version 0. A normal retry succeeded. Unknown versions, missing ownership, an unrecognized schema with Arabic data and unreadable bytes were rejected without reset. |
| [Repository](../app/test/features/daily_constants/repositories/daily_constants_repository_test.dart) | 24/24. Ten [mapping and constraint cases](../app/test/features/daily_constants/repositories/round_trip_cases.dart), ten [transaction cases](../app/test/features/daily_constants/repositories/transaction_cases.dart) and four [file cases](../app/test/features/daily_constants/repositories/file_persistence_cases.dart). Real SQLite with synthetic inputs and no network dependency. |
| Flutter VM | 76/76 including all earlier tests and [startup failure isolation](../app/test/storage_startup_test.dart). The unavailable Firebase plugin diagnostic is expected. |
| Flutter Chrome | 41/41 shared tests passed. Five native groups explicitly skipped. Test harness warnings about the font manifest, lifecycle channel and developer extensions persisted. |
| Git tooling | From the root, `python3 scripts/prompt_version_test.py -v` passed 9/9 and `python3 scripts/check_commit_version_test.py -v` passed 4/4. The incoming history passed `python3 scripts/check_commit_version.py --history HEAD` with 54 versioned commits and five before the manifest. |

The first generation flagged reserved SQL tokens. Quoting the function name and using conflict_data resolved them. A loading animation failed the narrow-screen regression test and was replaced with localized static text. Test assertions now use the generated snake_case JSON keys and the background executor's exception wrapper. Flutter compiled FFI imports before evaluating VM tags, so the two entry points use conditional imports. [Browser exclusions](../app/test/native_only.dart) explicitly identify the five native groups. No browser test is evidence of SQLite durability.

### Acceptance coverage

| Criterion | Status | Evidence and boundary |
|---|---|---|
| AC03 | PARTIAL | All six measurement types round-trip. False, zero and absence stay distinct. Integers through 9,007,199,254,740,991 survive Drift, SQLite and JSON. Invalid types, fractions, negatives and overflow fail. No recording workflow. |
| AC13 | PARTIAL | One reading per observation. First checkpoint, exact equality, jump, reopen and boundary minus 1 ms. No generated facts. Failed checkpoint, outbox or outer commit cannot publish a new boundary. No shared time validation. |
| AC14 | PARTIAL | File reopen, independent data after synthetic cascade, failed creation and safe retry passed. Upgrading from a previous production schema is NOT APPLICABLE TO IMP-03. Isolated Android reopen passed. Physical offline acceptance remains PENDING. |
| AC17 | PARTIAL | Parent plus history, totals, excuses, transitions and checkpoint are atomic with their pending operations. Injected failures in criteria, metadata, outbox and commit roll back. Concurrent writes serialize. Same-ID replay preserves later facts and rejects changed meaning. File reopen retains pending, sending, retry and conflict fixtures without network activity. Recording, correction and synchronization remain deferred. |

AC01 and AC06 retain their partial IMP-02 coverage. No AC01–AC28 criterion is closed by these checks.

### Initial device availability and procedure at implementation

`adb devices -l` reported no handset. `flutter devices` reported Linux and Chrome only. No settings or connectivity changes were attempted. Local-only transactions and injected SQLite failures test storage independently of network access. Real offline behavior on Android is PENDING.

1. Keep Wi-Fi and hotspot connectivity unchanged. With the Redmi Note 8 Pro on Android 11 attached, verify its identity, the installed package and signing compatibility. Use only an in-place `adb install -r build/app/outputs/flutter-apk/app-debug.apk` from `app/` if safe. Stop on any conflict. Never uninstall or clear data.
2. Verify package, version, cold launch, Arabic greeting, RTL, app reopening and absence of a storage failure. On Android the greeting follows a successful open. This alone cannot establish durable writes.
3. [Android integration test](../app/integration_test/storage_test.dart) uses a unique synthetic subdirectory and never opens the application database. It writes a parent, history, large integer and checkpoint, closes the file and reopens it to check pending operations and rollback protection. Use a safe development test installation with the same signing identity. The Flutter integration runner builds a separate test APK. Keep it distinct from acceptance of the inspected app APK.
4. Leave any real offline check to the owner in an environment independent of the shared connection. No request to interrupt connectivity. A phone restart is also deferred if it would affect tethering.

### Build evidence for 1.28.52+1

The request preview supplied the same overrides for both builds in `app/`.

```bash
flutter build apk --debug --build-name=1.28.52 --build-number=1
flutter build web --build-name=1.28.52 --build-number=1
```

- Android Debug passed. Build Tools 36.0.0 `aapt dump badging` and `apksigner verify --verbose` verified `com.saoudi.thawabiti`, version 1.28.52, code 1, minSdk 24, MainActivity, launcher icons, Thawabiti and ثوابتي, one signer and signature scheme v2. The APK includes native SQLite for arm64-v8a, armeabi-v7a and x86_64 and both backup exclusion resources. `build/app/outputs/flutter-apk/app-debug.apk` SHA-256 is `75754c07e59e22abd21970eb2cab61a2b29267862ac8b5215882e87a1dc5664d`. Flutter warned about future support for Gradle 9.3.1, AGP 9.1.1, Kotlin 2.4.10 and the firebase_core Kotlin plugin.
- Synthetic Web build and Wasm dry run passed. `build/web/version.json` matches 1.28.52+1. The build reported normal icon tree shaking. No Web SQLite persistence is claimed.

### Physical Android verification — 2026-12-23

**6/7 passed** on Redmi Note 8 Pro, Android 11 API 30, arm64. Target [698d31e](https://github.com/AbderrahmaneSAOUDI/Thawabiti/commit/698d31eb9996d6417cdb655be287484c61b78642), Debug `com.saoudi.thawabiti` 1.28.52+1. USBGuard initially blocked the ADB interface. Temporary per-device access and restarting the host ADB server made the phone visible in ADB and Flutter. The block was restored after testing without a permanent rule.

| Check | Result | Evidence |
|---|---|---|
| In-place installation | PASSED | The installed 1.27.49, target and test APKs had matching signer certificates. All three `adb install -r` operations succeeded. The app UID and original installation time were unchanged. No uninstall or data clearing. |
| Version | PASSED | Android reported 1.28.52, code 1. Installed base APK matched the exact SHA-256 above both initially and after restoration. |
| Cold start | PASSED | `am start -W` reported ok, COLD, 5582 ms. MainActivity resumed and the process crash buffer was empty during observation. |
| Arabic and RTL | PASSED | Screen captures showed «مرحبًا بك في ثوابتي» centered in correct Arabic reading order. Visual check only. |
| Close and reopen | PASSED | Force-stop followed by COLD, ok, 4706 ms, new process, same database inode and size (98,304 bytes), greeting visible without a storage error. |
| Isolated SQLite | PASSED | The temporary test APK ran the unchanged storage_test.dart through a result-reporting entry point. Logcat returned `THAWABITI_SQLITE_RESULT=true count=1`. The unique synthetic file reopened with the Arabic parent, exact 9,007,199,254,740,991, three Pending operations including save, and a TimeGuard contradiction at midnight minus 1 ms. The production database checksum was unchanged before and after the test and restoration. |
| Real offline | PENDING — DEFERRED TO IMP-10 | An active default network was present, Wi-Fi enabled and airplane mode off at both checks. No connectivity changes or reboot. Local SQLite success does not establish offline acceptance. |

After reinstalling the original APK, the first start command timed out despite MainActivity subsequently resuming. A fresh force-stop and launch returned ok, COLD, 4366 ms, the Arabic greeting and no crash entries for that process. At the time of the check, IMP-03 and M1 were awaiting owner acceptance.

### Owner decision — 2026-12-23

**IMP-03 — COMPLETED · Milestone M1 — COMPLETED**. Owner accepted the implementation and 6/7 physical checks on 1.28.52+1. [IMP03-D01](../TODO/99_COMPLETED.md#imp03-d01) defers only real Android offline verification to the [mandatory IMP-10 task](../TODO/06_TESTING.md#imp-10). This check remains pending. AC01, AC03, AC06, AC13, AC14 and AC17 remain PARTIAL. No acceptance criterion changed to PASSED.

## IMP-04

2026-12-23 · `1.28.55+1` · [حدود الخدمة](09_ARCHITECTURE.md#imp-04). نقطة البداية `678cc0d` على main بالإصدار `1.28.54+1`. الأعداد التالية متداخلة ولا تُجمع.

| الفحص من app/ | خط الأساس | النتيجة |
| --- | --- | --- |
| `flutter test -r expanded` | 76 | 116 PASSED |
| `flutter test --platform chrome -r expanded` | 41 وخمس مجموعات متخطاة | 62 PASSED وست مجموعات SQLite أصلية متخطاة |
| `dart test -p vm test/core/time test/features/daily_constants/models` | — | 58 PASSED لكل من TZ=Pacific/Kiritimati وTZ=America/Los_Angeles |
| الأمر نفسه مع `-p chrome` | — | 58 PASSED |

- نجحت أوامر إعداد المشروع في رأس الملف وتهيئة الترجمات والتوليد وفحص التنسيق للملفات المعنية و`flutter analyze`. صُححت ملاحظات الأقواس وفُصل اختبار الملف عن تهيئة قاعدة الذاكرة لتجنب تحذير تعدد اتصالات Drift.
- [اختبارات المجال](../app/test/features/daily_constants/models/mod_constant_change_test.dart) تشمل حدود اليوم والدقيقة والسنة الكبيسة، تأكيد اليوم، التغييرات الدلالية، الانتقالات التسعة والقراءة حول السريان. [اختبارات الخدمة](../app/test/features/daily_constants/services/management_cases.dart) تشمل التركيبات الـ18، حالات دورة الحياة، ساعة Riverpod، التزامن، إعادة المحاولة، توافق IMP-03 وتراجع المعاملة عند فشل الأب والمعيار وOutbox والالتزام النهائي.
- نجح `flutter build apk --debug` و`flutter build web` مع `--build-name=1.28.55 --build-number=1`. تحقق إصدار Web في version.json. ظهرت تحذيرات توافق مستقبلي تخص Gradle وAGP وKotlin وfirebase_core. بقيت الاعتماديات مقفلة.
- تحقّق aapt وapksigner من `build/app/outputs/flutter-apk/app-debug.apk` للحزمة `com.saoudi.thawabiti` بالإصدار 1.28.55 والرمز 1 وتوقيع v2. وُجدت libsqlite3.so لكل من arm64-v8a وarmeabi-v7a وx86_64. بصمة SHA-256 للحزمة `36aefd6fd09df139cc2a718f8dbe23a0f00fd0e5a9f20085c2c1a94851bf5eb5` ولشهادة التوقيع `55787f49f6c58e5dee8319e1cbee67f2f11b8a381cad1698fa7483f9d304a12e`.
- أظهر Flutter وADB هاتف Redmi Note 8 Pro بنظام Android 11 وAPI 30 بعد إذن المالك الدائم لهذا الجهاز في وضع ADB. تطابقت شهادة الإصدار السابق 1.28.52 وشهادتا الحزمتين. نجح `adb install -r` والتشغيل البارد. شُغّل [اختبار التكامل](../app/integration_test/storage_test.dart) بحزمة مؤقتة arm64 من نسخة معزولة ومشغّل يطبع نتيجة allTestsPassed. أبلغ الهاتف `THAWABITI_SQLITE_RESULT=true count=2`. شمل الاختبار السابق دقة العدد ونقطة الزمن. شمل [السيناريو الجديد](../app/test/features/daily_constants/services/reopen_scenario.dart) إنشاء ثابت وتعديل تكوينه الأول وتفاصيله وإصدار 2 وتعديله وإلغاءه وإصدار 3، ثم إعادة فتح الملف والتحقق من التاريخ [1، 3] والعمليات السبع وإعادة الطلبات.
- أُعيد تثبيت APK الأصلي وتطابقت بصمته مع الحزمة المثبتة. نجح التشغيل البارد الإضافي وظهرت التحية العربية. تطابقت بصمة ملف قاعدة المستخدم قبل التثبيت وبعده وبعد التكامل والاستعادة وإعادة الفتح. لم تُسجّل محتويات القاعدة أو بصمتها في Git. لم تتغير الشبكة أو الساعة.
- AC02 وAC10 **PARTIAL**. تبقى الأهلية والجدولة الكاملة وحساب الحصة ونتائج الماضي للمراحل اللاحقة. بقيت AC01/03/06/13/14/17 جزئية. اختبار Offline الحقيقي **PENDING** وفق [IMP03-D01](../TODO/99_COMPLETED.md#imp03-d01) في IMP-10. لم تُختبر واجهة تحرير نهائية أو مزامنة في هذه المرحلة.

### IMP04-R01

2026-12-23 · `1.28.56+1` · نقطة البداية `f7c9429f045848f61a623cd834be7899f7de5426` · المواصفة 4.0.0 والتصميم 1.0.1 والمخطط المحلي 1.

قبل تعديل كود المجال، فشل اختبار المقارنة بعد 1ms على Dart VM واختبارا الخدمة بعد 1ms في الذاكرة و5 ثوانٍ في ملف SQLite. أبلغت الاختبارات عن `ChangeFailure.stalePreview` في `ChangePreview.checkConfirmation` عند السطر 297. كانت المقارنة تستخدم لحظة تنفيذ الإلغاء المتغيرة عند إعادة التخطيط داخل المعاملة.

- يقارن [التصحيح](../app/lib/features/daily_constants/models/mod_constant_change.dart) حد سريان الإصدار المستقبلي نفسه ويتجاهل تغير فرصة هدف الوقت الجاري عند الإلغاء فقط. تبقى هوية العملية والثابت والرقم والمعايير والتاريخ وحماية الساعة خاضعة للتحقق. يبقى الإيصال مطابقًا لعقده السابق.
- تغطي [اختبارات المجال](../app/test/features/daily_constants/models/mod_constant_change_test.dart) مرور الوقت عند الإنشاء والجدولة والتحرير والإلغاء وعبور دقيقة هدف قائم ورفض اختلاف اليوم والثابت والعملية. تحققت [اختبارات الخدمة](../app/test/features/daily_constants/services/management_cases.dart) من تعديل البداية قبل التفعيل وبقاء تأكيد البداية اليوم إلزاميًا، ورفض الإلغاء عند السريان وبعده وعند تعارض TimeCheckpoint وتبديل الإصدار أو حد سريانه أو تحرير معاييره في الملي ثانية نفسها. يعيد فشل إدراج عملية الإلغاء في Outbox صفوف الثابت والمعايير ونقطة الزمن والعمليات إلى حالتها السابقة.
- يستخدم [سيناريو إعادة الفتح](../app/test/features/daily_constants/services/reopen_scenario.dart) ساعة TestClock. يؤكد الإلغاء بعد 5 ثوانٍ ويتحقق من وقت الحفظ وغياب موعد سريان جديد وتطابق إيصال الإعادة. يبقى last_version_no مساويًا لـ2 ويصدر الرقم 3. بعد إعادة الفتح يبقى التاريخ [1، 3] والعمليات السبع دون تكرار.

بعد التصحيح نجح إعداد الاعتماديات المقفلة والتوليد و`flutter analyze --no-pub`. نجح `dart format --output=none --set-exit-if-changed` للملفات الـ47 غير الفارغة المتتبعة ضمن lib وtest وintegration_test. شمل الفحص الأوسع 35 ملف Dart فارغًا سابقًا يقترح المنسق إضافة سطر إليها. تُركت دون تعديل.

| الفحص | النتيجة |
| --- | --- |
| اختبارات نموذج التغيير والخدمة المركزة | 46/46 |
| Dart VM للمجال في Pacific/Kiritimati وAmerica/Los_Angeles | 61/61 لكل منهما |
| Dart Chrome للمجال | 61/61 |
| Flutter VM الكامل | 122/122 |
| Flutter Chrome الكامل | 65 ناجحًا و6 مجموعات SQLite أصلية متخطاة |
| Web Build | نجح وتطابق version.json مع 1.28.56+1 |

نجح بناء Android Debug مع `--build-name=1.28.56 --build-number=1`. تحقق aapt وapksigner من الإصدار والتوقيع. بصمة SHA-256 لحزمة التطبيق `b02390df20d403db69fd758005c736356c6fe9d57a793786c08b34196dcd5cb6`. ظهرت تنبيهات توافق مستقبلية تخص Gradle وAGP وKotlin وfirebase_core.

على Redmi Note 8 Pro بنظام Android 11 وAPI 30، استُخدمت نسخة بناء مؤقتة arm64 بتوقيع الحزمة الأصلية ومشغّل يقرأ allTestsPassed من [اختبار التكامل](../app/integration_test/storage_test.dart). انتهت مهلة انتظار `am start -W`، وأبلغ سجل عملية الاختبار نفسها `THAWABITI_SQLITE_RESULT=true count=2`. استخدم الاختبار ملفين اصطناعيين منفصلين ولم يفتح قاعدة المستخدم. تطابقت بصمة ملف القاعدة قبل الاختبار وبعد تركيب حزمة الاختبار وبعد التنفيذ وبعد إعادة الحزمة الأصلية `1.28.55+1` بواسطة `adb install -r`. تطابقت أيضًا بصمة الحزمة المستعادة مع الحزمة التي كانت مثبتة. لم تتغير إعدادات الاتصال أو الساعة. يبقى Offline الحقيقي **PENDING** في IMP-10 وفق IMP03-D01.

### IMP04-CLOSURE

2026-12-23 · Redmi Note 8 Pro · Android 11 / API 30 / ARM64 · `com.saoudi.thawabiti` · Version Code 1.

- تطابق HEAD وorigin/main عند `065e0d078e6c24199aa6900ae033948932623d42`. طابقت حزمة التصحيح الأصلية بصمة IMP04-R01 أعلاه. تحقق apksigner من شهادة Debug المشتركة مع 1.28.55 المثبت، SHA-256 `55787f49f6c58e5dee8319e1cbee67f2f11b8a381cad1698fa7483f9d304a12e`.
- نجح تحديث 1.28.55 إلى 1.28.56 بواسطة `adb install -r`. تطابقت بصمة APK المثبت. نجح تشغيلان باردان وظهرت «مرحبًا بك في ثوابتي» بالعربية من اليمين إلى اليسار دون خطأ تخزين. لم تتغير بصمة ملف SQLite.
- نجح إعداد الاعتماديات المقفلة والتوليد والتحليل وبناء Android Debug بخياري `--build-name=1.28.57 --build-number=1`. بصمة SHA-256 للحزمة `00b1734c02ffd51cff2389fc6a783b6878689ab06b610fea6373331de1324f39`. أكد aapt الاسمين Thawabiti وثوابتي وربط icon وroundIcon. احتوت الحزمة على 15 صورة لخمس كثافات وملفّي الأيقونات التكيفية وlibsqlite3.so لثلاث معماريات.
- نجح Flutter VM ‏122/122 وChrome ‏65 مع تخطي ست مجموعات أصلية. نجح الفحص المركز 46/46 وDart للمجال 61/61 على كل من VM وChrome. الأعداد متداخلة. أعيد بناء اختبار التكامل من الالتزام أعلاه في نسخة معزولة لهدف ARM64 بالتوقيع نفسه. أبلغت عملية الاختبار على الهاتف `THAWABITI_SQLITE_RESULT=true count=2` وبقي ملف المستخدم مطابقًا.
- نجح بناء Web للمعاينة وتطابق version.json مع 1.28.57+1. عرض Chrome التحية العربية وعنوان ثوابتي، وطلب favicon بحالة HTTP 200 وفك ترميز الموارد الخمسة بالأحجام المحددة. تحقق اختبار الاتجاه من RTL. بقيت تحذيرات Gradle وAGP وKotlin وfirebase_core المستقبلية.
- نجح `adb install -r` للحزمة النهائية. تطابقت بصمة APK المثبت مع البناء وبقيت بصمة قاعدة المستخدم مطابقة لما قبل التحديثين. ظهر اسم Thawabiti على شاشة MIUI الرئيسية مع أيقونة دائرية واضحة دون قص أو شعار Flutter. نجح التشغيل من الأيقونة وإعادة التشغيل منها بعد إيقاف العملية. تطابقت منطقة التحية مع التصحيح دون خطأ تخزين أو انهيار.
- لم يعرض المشغّل درج تطبيقات منفصلًا، وفتح السحب لأعلى البحث. اقتصر قبول الهاتف على سطح التشغيل المتاح وقناعه الدائري. فُحصت الدائرة التقليدية والمربع والقناع المستدير محليًا، وفُحصت حدود الأمان لموارد Web. لم تتغير إعدادات المشغّل أو الاتصال. يبقى Offline الحقيقي معلقًا وفق IMP03-D01.

## IMP-05

2026-12-23 · `1.28.58+1` · [محرك الجدولة والأهلية](09_ARCHITECTURE.md#imp-05). نقطة البداية `b8f057ca6a28face78c1c0a2e16244cde7932ac4` على `main` بالإصدار `1.28.57+1`. الأعداد التالية متداخلة ولا تُجمع.

| الفحص من `app/` | خط الأساس | النتيجة |
| --- | --- | --- |
| `dart format` (15 ملفًا معنيًا) | — | 0 تغييرات |
| `flutter analyze --no-pub` | 0 مشكلات | 0 مشكلات |
| `dart test -p vm` (مع `TZ=Pacific/Kiritimati` و`TZ=America/Los_Angeles`) | 61 | **84/84 PASSED** لكل منطقة زمنية |
| `dart test -p chrome` | 61 | **84/84 PASSED** |
| `flutter test -r compact` (VM) | 122 | **148/148 PASSED** |
| `flutter test --platform chrome -r compact` | 65 (6 متخطاة) | **88 PASSED** و**7 مجموعات SQLite أصلية متخطاة** |
| Android Integration (`integration_test/storage_test.dart`) | 2 | **3/3 PASSED** على Redmi Note 8 Pro (Android 11 / API 30 / ARM64) |

- تغطي [اختبارات `ScheduleResolver`](../app/test/features/daily_constants/services/schedule_resolver_test.dart) التفعيل (S02–S04)، جميع أقنعة `SpecificDays` الـ127، الانتقالات التسعة بين أنماط التكرار، فجوات أرقام الإصدارات ورفض التاريخ غير المتسق، سيناريوهات دورة الحياة الستة وحماية اليوم والحدود (±1ms وترتيب `transition_no`)، فرصة `TimeTarget` وفوات الموعد، هوية الحصة الأسبوعية والانتقالات وسط الأسبوع وعند السبت، قراءة التاريخ المغلق أثناء رجوع الساعة، والمعاينة المستقبلية دون تعديل `TimeGuard`.
- تغطي [اختبارات Snapshot](../app/test/features/daily_constants/repositories/schedule_snapshot_cases.dart) وسيناريو [إعادة الفتح](../app/test/features/daily_constants/services/schedule_reopen_scenario.dart) قراءة ساعة واحدة لكل تحديث، ثبات الجداول التسعة وعدم إنشاء بيانات مشتقة، عدم تقدم `TimeCheckpoint` بسبب المعاينة، بقاء الأعذار دون أثر على الأهلية البنيوية، وتطابق النتائج بعد إغلاق SQLite وإعادة فتحها.
- أُضيفت اختبارات `LogicalCalendar.weekday` و`LogicalCalendar.addDays` و`TimeGuard.logicalDate`.
- نجح `flutter build apk --debug --build-name=1.28.58 --build-number=1` و`flutter build web --build-name=1.28.58 --build-number=1` وتطابق `build/web/version.json` مع `1.28.58+1`. تحقّق `aapt` و`apksigner` من `com.saoudi.thawabiti` والإصدار `1.28.58` والرمز `1` و`minSdk 24` والاسمين `Thawabiti` و`ثوابتي` وتوقيع v2 (`55787f49f6c58e5dee8319e1cbee67f2f11b8a381cad1698fa7483f9d304a12e`) ووجود `libsqlite3.so` للمعماريات الثلاث وموارد الأيقونات الـ15 وملفّي Adaptive Icon. بصمة SHA-256 للحزمة: `b2ee1e2ca81ed29a1765efc42fb286bbdc4a77296df3f56c95359c72155ca17a`. ظهرت تحذيرات التوافق المستقبلي المعتادة لـGradle وAGP وKotlin و`firebase_core`.
- **ملاحظة الهاتف الحقيقي (PENDING لإعادة التثبيت):** شُغّل `flutter test -d 79ofdilbz995kbir integration_test/storage_test.dart` واجتازت الاختبارات الثلاثة المعزولة على الهاتف، إلا أن مشغّل Flutter الافتراضي ألغى تثبيت الحزمة `com.saoudi.thawabiti` تلقائيًا بعد انتهاء الاختبار (مما أزال ملف القاعدة الفارغ الناتج عن شاشة الترحيب؛ لا توجد واجهات إدخال بيانات شخصية بعد). عند إعادة تثبيت الحزمة العادية `1.28.58+1` عبر `adb install -r` أعاد نظام MIUI: `INSTALL_FAILED_USER_RESTRICTED: Install canceled by user`. إعادة التثبيت والتحقق من التشغيل البارد وإعادة الفتح والترحيب العربي على الهاتف **PENDING** بانتظار فتح شاشة الهاتف والموافقة على التثبيت عبر USB.
- **AC02 / AC06 / AC09:** تغطية **PARTIAL** ضمن حدود الجدولة والأهلية فقط. تبقى `AC01/03/10/13/14/17` جزئية. يبقى اختبار Offline الحقيقي **PENDING — DEFERRED TO IMP-10** وفق [IMP03-D01](../TODO/99_COMPLETED.md#imp03-d01).
- الحالة: `IMP-05 — IMPLEMENTED — AWAITING VERIFICATION / OWNER ACCEPTANCE`. تبقى M2 مفتوحة وIMP-06 غير مأذون بها.

### IMP05-R01

2026-12-23 · `1.28.59+1` · عزل حزمة اختبارات التكامل على Android عن حزمة التطبيق الشخصي `com.saoudi.thawabiti` بصورة دائمة.

- أُضيفت نكهتا Android داخل [build.gradle.kts](../app/android/app/build.gradle.kts):
  - `prod` (الافتراضية): `com.saoudi.thawabiti` بالاسمين `Thawabiti` / `ثوابتي`.
  - `integration`: `com.saoudi.thawabiti.integration` بالاسمين `Thawabiti Integration` / `ثوابتي اختبارات` ([English](../app/android/app/src/integration/res/values/strings.xml)، [Arabic](../app/android/app/src/integration/res/values-ar/strings.xml)).
- أُضيفت الأداة الآمنة الدائمة [run_android_integration.py](../scripts/run_android_integration.py) واختباراتها [run_android_integration_test.py](../scripts/run_android_integration_test.py). تُجبر الأداة استخدام `--flavor integration` وترفض أي معرّف حزمة غير معزول أو هدف خارج `integration_test/*_test.dart`. كما تلتقط حالة `com.saoudi.thawabiti` (`userId`، `firstInstallTime`، `versionName`، `versionCode`، وبصمة الـDB في الذاكرة دون طباعة بيانات شخصية أو بصمات) قبل الاختبار وبعده، وترفض النجاح عند أي تغيير أو إلغاء تثبيت.
- **الأمر الدائم المعتمد لاختبارات Android المعزولة (من جذر المستودع):**

```bash
python3 scripts/run_android_integration.py -d <DEVICE_ID> --target integration_test/storage_test.dart
```

- **نتائج التحقق المحلي:**
  - `python3 -m unittest discover -s scripts -p '*_test.py' -v`: **18/18 PASSED** (5 لاختبار العزل، 9 لنظام الإصدار، 4 لفحص التزامات Git).
  - `flutter build apk --debug --flavor prod --build-name=1.28.59 --build-number=1`: `com.saoudi.thawabiti`، `1.28.59+1`، `Thawabiti` / `ثوابتي`، توقيع v2 (`55787f49...`)، SHA-256: `3b270dc75c73d2a44875c6df9c231846e4bde1fa9d857ff1a18b0ca65ef87a9d`.
  - `flutter build apk --debug --flavor integration --build-name=1.28.59 --build-number=1`: `com.saoudi.thawabiti.integration`، `1.28.59+1`، `Thawabiti Integration` / `ثوابتي اختبارات`، توقيع v2 (`55787f49...`)، SHA-256: `407d949d6c0b84aaea0031edd6efeca58269834fab80d31c8aa33530892c2bfa`.
- **التحقق على الهاتف الحقيقي (PASSED — 2026-12-23):**
  - **الجهاز:** `Redmi Note 8 Pro` · Android 11 / API 30 / ARM64 (`79ofdilbz995kbir`).
  - **فحوص Regression المحلية قبل التثبيت:**
    - `python3 -m py_compile scripts/run_android_integration.py` و`python3 -m unittest discover -s scripts -p '*_test.py' -v`: **18/18 PASSED**.
    - `flutter analyze --no-pub`: **0 مشكلات**.
    - `flutter test -r compact` (VM): **148/148 PASSED**.
    - `flutter test --platform chrome -r compact`: **88 PASSED** و**7 مجموعات SQLite أصلية متخطاة**.
    - تأكيد بقاء `Schema 1` والجداول التسعة دون أي تغيير.
  - **تثبيت النكهة `prod` الأولى (`1.28.59+1`):** نجح `adb install -r` وتطابقت البصمة (`INSTALLED_PROD_MATCH=true`)، ونجح التشغيل البارد (`LaunchState: COLD`, `Status: ok`) مع `userId=10826`، `firstInstallTime=2026-12-23 13:17:49`، وإنشاء ملف القاعدة المحلي (`DB_FILES_COUNT=1`).
  - **تشغيل اختبارات التكامل المعزولة:** `python3 scripts/run_android_integration.py -d 79ofdilbz995kbir`:
    - تم التثبيت والتنفيذ حصريًا داخل `com.saoudi.thawabiti.integration` (`--flavor integration`).
    - النتائج: **3/3 PASSED** (`IMP-05 synthetic schedule and eligibility reopen`, `IMP-04 synthetic criteria and durable retries`, `reopen a separate synthetic file and its pending operation`).
    - وُسّع فحص البصمة ليشمل `*.sqlite`, `*.sqlite-wal`, `*.sqlite-shm`, `*.sqlite-journal` مرتّبةً بـ`sort` في الذاكرة دون طباعة بيانات شخصية أو بصمات.
    - النتيجة البعدية: `Post-check PASSED: com.saoudi.thawabiti preserved unchanged (same userId, install time, version, and local DB state).`
    - بقي التطبيق الشخصي مثبّتًا وقابلًا للتشغيل بعد الاختبارات (`LaunchState: COLD`, `Status: ok`, `PROCESS_ALIVE=1`).
  - **تحديث الإصدار النهائي الموضعي (`1.28.60+1`):**
    - بُني `app-prod-debug.apk` بالإصدار `1.28.60+1` (SHA-256: `307ec5a0e22c13d460e11fcd0e19f3b409f6b16db9dd63eb093e2c2a4d2a8fdd`).
    - نجح `adb install -r` مع تطابق البصمة (`INSTALLED_PROD_MATCH=true`) وبقاء ملفات القاعدة و`WAL` مطابقة تمامًا (`DB_UNCHANGED_ACROSS_UPDATE=true`) ونفس `userId=10826` و`firstInstallTime=2026-12-23 13:17:49`، ونجح التشغيل البارد (`LaunchState: COLD`, `Status: ok`, `PROCESS_ALIVE=1`).
  - **الحالة:** `IMP05-R01 — VERIFIED` · `IMP-05 — AWAITING OWNER ACCEPTANCE` · `M2 — OPEN` · `IMP-06 — NOT STARTED`.
  - يبقى Offline الحقيقي **PENDING — DEFERRED TO IMP-10** وفق [IMP03-D01](../TODO/99_COMPLETED.md#imp03-d01).


### IMP-05 owner acceptance — 2026-12-23

[قرار المالك](../TODO/99_COMPLETED.md#imp05-closure): **IMP-05 — COMPLETED — OWNER ACCEPTED**؛ **IMP05-R01 — VERIFIED — OWNER ACCEPTED**. النتائج أعلاه تاريخية ومقبولة ضمن نطاقها، بما في ذلك 18/18 Python و148/148 VM و88 Chrome مع تخطي 7 مجموعات SQLite أصلية و3/3 Android. الأعداد متداخلة ولا تُجمع. حماية قاعدة البيانات مثبتة في ظروف الاختبار والتحديث المسجلة ولا تمثل ضمانًا مطلقًا. يبقى AC02 وAC06 وAC09 وAC01 وAC03 وAC10 وAC13 وAC14 وAC17 جزئية؛ M2 مفتوحة وIMP-06 لم تبدأ.

**تحقق مهمة الإغلاق الجديدة:** بُني `app-prod-debug.apk` بالإصدار `1.28.61+1` للحزمة `com.saoudi.thawabiti`، ونجح فحص توقيع APK. نجح التحديث الموضعي على Redmi Note 8 Pro مع ثبات هوية التثبيت وحالة ملفات SQLite وWAL وSHM وJournal قبل التحديث وبعده، وتطابق الإصدار المثبت. نجح التشغيل البارد (`Status: ok`, `LaunchState: COLD`, `PROCESS_ALIVE=1`). لا يمثل ذلك ضمانًا ضد كل حالات فقد البيانات. نجحت اختبارات Python (18/18) وFlutter VM (148/148) والتحليل (0 مشكلات). نجح Chrome في 88 اختبارًا مع تخطي 7 مجموعات SQLite أصلية.

## IMP-06 — verification in progress

- Focused VM coverage exercises daily Strict evaluation, quota calculations, first-day acknowledgment, future and pre-activation Time rejection, absence versus explicit values, record and excuse coexistence, abstinence, rollback, operation replay and generation mismatch, failure of fact/outbox writes, and reopening an independent synthetic SQLite file. Corrections used for Q06 are test facts; the IMP-07 correction workflows are not implemented.
- `flutter analyze --no-pub`: passed with no issues. `flutter test --no-pub -r expanded`: 171 passed. `flutter test --no-pub --platform chrome -r expanded`: 97 passed and 8 native groups skipped. Dart VM/Chrome domain run: 144 passing executions across both platforms. These runs overlap and their counts must not be added. A subsequent focused Chrome run passed 10 tests; counts overlap.
- Python: `prompt_version_test.py` 9, `check_commit_version_test.py` 4, `run_android_integration_test.py` 5 passed. `python3 -m unittest discover -s scripts -p 'test_*.py'` selected no tests because these scripts use the `_test.py` suffix.
- Android integration adds a synthetic recording/reopen/retry case to `integration_test/storage_test.dart`. No connected ADB device was available; no Android integration, personal data check, installation or physical acceptance was performed for IMP-06. The isolated runner remains mandatory. IMP05-R01 remains owner accepted based on its previous evidence, not a new phone run.
- AC03, AC04, AC06, AC07 and AC08 remain **PARTIAL**, with limits in the [acceptance matrix](../TODO/IMP06_ACCEPTANCE_MATRIX.md). Historical correction workflows remain in IMP-07. IMP03-D01 remains pending for IMP-10. M2 remains open; owner acceptance has not been given.
- Final focused recording suite: 14/14 passed, including concurrent increment/decrement serialization and rejected negative totals. The full VM count above precedes this final additional test.
- Final `1.28.62+1` builds passed: `flutter build apk --no-pub --debug --flavor prod` and `flutter build web --no-pub`. `aapt` confirmed `com.saoudi.thawabiti`, version `1.28.62`, code `1`, minSdk `24` and Arabic/English launcher labels. `apksigner` verified v2 with one signer; the signing certificate matches the previously documented debug certificate. Web `version.json` reports `1.28.62` / `1`. Existing Kotlin/Gradle compatibility and Web Wasm dry-run warnings were emitted.

## IMP06-R01 — verification in progress

Owner decision 2026-12-23 authorizes exact Quantity conversions mL/L and m/km in both directions, plus Duration ms/min/h, without changing original storage units or accepting the phase. VM/Chrome pure conversion tests cover both directions and rejection of inexact and incompatible units. The recording path also tests transaction replay and conversion. `flutter analyze --no-pub` passed; Flutter VM 178 passed; Flutter Chrome 101 passed with 8 native groups skipped; timezone-isolated VM suites passed 65 tests in each environment; Python tools passed 18 tests. These counts overlap. Android and final build evidence must be assessed separately; the previous 4/4 isolated phone test preceded the final Quantity changes.

Final IMP06-R01 verification for `1.28.63+1`: Android prod and synthetic Web builds passed; Web version.json matched. The APK package was `com.saoudi.thawabiti` with code 1 and a verified v2 signature matching the installed application. The final isolated Android integration suite passed 4/4, including Quantity conversion/retry/reopen, Duration and future-week cases; the runner's post-check found the personal package identity and local database state unchanged during integration. A verified in-place update preserved user ID, first install time and the captured SQLite/sidecar state; the installed APK matched the build. Launch returned `Status: ok` and the process was alive, but Android reported HOT after force-stop, so cold launch is pending. Visual verification remained pending because the device was in use. No connection settings were changed. IMP03-D01 remains deferred to IMP-10.

IMP06-R01 follow-up: `dart test -p vm -p chrome test/core/time test/features/daily_constants/models test/features/daily_constants/services/completion_evaluator_test.dart -r expanded` completed with 152 passing platform executions. These overlap earlier Flutter and focused test counts. The phone was in active use during the follow-up; cold launch and visual verification remain pending. The owner decision and earlier in-place update do not constitute acceptance of IMP-06 or closure of M2.

IMP06-R01 physical follow-up: read-only inspection confirmed Redmi Note 8 Pro, Android 11/API 30, installed prod version 1.28.63+1, byte identity with the final APK and a compatible signing certificate. Package identity and database-state inspection were available. No reinstall or screen capture was performed. Cold launch and visual verification require the owner’s explicit permission and remain pending; the earlier integration and update evidence is unchanged.

IMP06-R01 authorized physical follow-up: after explicit owner permission, the prior `com.saoudi.thawabiti` process was absent following force-stop, then Android reported `Status: ok`, `LaunchState: COLD`, and the newly launched process remained alive (3673 ms). The app-focused screen showed the Arabic welcome without an apparent error; the current process log contained no fatal marker. In this application the welcome appears after the storage/schedule provider succeeds, supporting successful local database opening, not a complete integrity audit. The visible centered greeting does not by itself prove every RTL layout, and the launcher icon/name require separate visual confirmation. No other application was stopped and no connectivity or clock settings were changed. Earlier data-preservation evidence remains distinct.

The owner subsequently confirmed that the launcher name and icon are correct. The observed screen contains only a centered Arabic greeting, so it does not expose directional controls for a broader physical RTL layout check. The existing widget test checks `Directionality.rtl` for Arabic; this is automated evidence rather than a visual test of future screens. Within the current shell, physical cold launch, visible greeting and owner-confirmed launcher identity are verified; owner acceptance of IMP-06 remains separate.

### IMP-06 & IMP06-R01 owner acceptance — 2026-12-23

**`IMP06-R01 — VERIFIED — OWNER ACCEPTED` · `IMP-06 — COMPLETED — OWNER ACCEPTED` · `M2 — COMPLETED — OWNER ACCEPTED`.** See [owner decisions](../TODO/99_COMPLETED.md#imp06-closure). Accepted phone version remains **`1.28.63+1`**; administrative closure version `1.28.64+1` was not rebuilt or installed on the device.

| Finding | Accepted Status | Reference |
| --- | --- | --- |
| IMP06-F01 | FIXED — OWNER ACCEPTED | Future weeks without actual completion or unnecessary checkpoint/Outbox updates |
| IMP06-F02 | FIXED — OWNER ACCEPTED | Exact Duration (`ms`/`min`/`h`) and Quantity (`mL`/`L`, `m`/`km`) conversions |
| IMP06-F03 | VERIFIED — OWNER ACCEPTED | Recorded automated test evidence |
| IMP06-F04 | VERIFIED — OWNER ACCEPTED | Physical Android verification within recorded limits |

Recorded evidence for `1.28.63+1` (counts overlap and must not be added; skipped groups are not passed tests): Flutter Analyze `0` issues, Flutter VM `178` passed, Flutter Chrome `101` passed (`8` native groups skipped), Dart VM/Chrome `152` passing platform executions, Python tools `18/18`, Android Integration `4/4`, Android `prod` and synthetic Web builds PASSED, APK v2 signature verified, in-place update and data preservation verified within recorded checks, `LaunchState: COLD`, `Status: ok`, process alive, Arabic greeting verified, owner-confirmed launcher icon and name, widget test `Directionality.rtl`, and `69` versioned commits before this request.

Physical verification limitations: the centered Arabic greeting appears after storage/schedule initialization succeeds (supporting local DB opening, not a full integrity audit); data-preservation evidence during integration and in-place update is separate from the launch check; the current screen lacks directional controls for broader physical RTL inspection (covered by the widget test for the shell). `AC03/04/06/07/08` remain **PARTIAL**. `IMP03-D01` remains **PENDING — DEFERRED TO IMP-10**.

### COMMIT-NUMBERING-01 verification — 2026-12-23

- `python3 -m py_compile` on all 6 scripts under `scripts/`: **PASSED**.
- `python3 scripts/check_commit_version_test.py -v`: **13/13 PASSED**.
- `python3 scripts/prompt_version_test.py -v`: **9/9 PASSED**.
- `python3 scripts/run_android_integration_test.py -v`: **5/5 PASSED**.
- `python3 -m unittest discover -s scripts -p '*_test.py' -v`: **27/27 PASSED** (overlaps the three individual script suites above; do not sum).
- `cd app && flutter analyze --no-pub`: **0 issues**.
- Pre-commit mixed history audit (`python3 scripts/check_commit_version.py --history HEAD` at `62afcf69860f16a20ef2dc17d920552f2405a424`): `Total Commits: 74`, `Pre-Manifest Commits: 5`, `Legacy Versioned Commits: 69`, `New Numbered Commits: 0`, `Invalid Commits: 0`, `Latest Commit Number: none`, `Next Expected Commit Number: C0075`, `Transition Anchor Verification: OK`.
- Flutter domain/widget/Android suites were not re-run for this administrative/tooling change; `1.28.63+1` evidence remains historical and accepted as recorded above.

## AIM-01-A — Android build evidence

For published commit `caad8623004466e1baf44a2ef6cd5f3c76bb8f44`, `flutter build apk --debug --flavor prod` and the synthetic Web build succeeded for `1.28.74+1`. The production debug APK reports package `com.saoudi.thawabiti`, version name `1.28.74` and version code `1`; `apksigner` verifies v2 signing with debug certificate SHA-256 `55787f49f6c58e5dee8319e1cbee67f2f11b8a381cad1698fa7483f9d304a12e`. Its SHA-256 is `a83d11f12967412467d0d87fe4e730730262d4bda4c0eccb38d82c22fa51396d`; Web `version.json` reports `1.28.74` and build `1`.

`adb devices -l` and USB enumeration showed no phone in the physical verification follow-up. The installed package version and signing identity, isolated Android integration, in-place update, cold launch, storage initialization and preservation of personal data are **PENDING** for this APK. No device changes or connectivity changes were made. The later documentation-only application version is not represented as a phone-tested build. M3 remains pending physical verification and owner acceptance.

Subsequently Redmi Note 8 Pro (`79ofdilbz995kbir`) became available. The installed production package reported `1.28.63+1`; its signing certificate matched the `1.28.74+1` APK. The isolated integration runner attempted installation, but Android returned `INSTALL_FAILED_USER_RESTRICTED: Install canceled by user`; no integration tests ran. The runner's post-check confirmed the production package identity, version and captured local database state were unchanged. An integration-package uninstall attempt also returned `DELETE_FAILED_INTERNAL_ERROR`. The production APK was not installed in this attempt; physical acceptance remains pending.

Physical follow-up after the owner made the phone ready: `scripts/run_android_integration.py -d 79ofdilbz995kbir` passed **4/4** using the separate integration package, and its post-check reported the production identity, version and captured SQLite/sidecar state unchanged. These synthetic tests cover the existing recording, schedule, criteria and storage scenarios; they are not a physical exercise of every IMP-07/08 acceptance criterion. The integration test package was built from the then-current `1.28.76+1` workspace; the production APK was the previously verified `1.28.74+1` artifact.

`adb install -r` successfully updated the personal app from `1.28.63+1` to `1.28.74+1`. Immediately before and after installation, user ID, first install time and the captured SQLite and sidecar fingerprints matched; the installed APK bytes matched the verified APK. After force-stopping this app, `am start -W` reported `Status: ok` and `LaunchState: COLD`; its process remained alive and the inspected process log contained no fatal exception marker. The Arabic welcome appeared after storage/schedule initialization, supporting successful database opening, but does not establish a complete integrity audit or exercise statistics and correction flows on the production UI. No connectivity settings were changed. The owner subsequently accepted M3 within these limits; acceptance coverage not demonstrated by these checks remains pending.

## IMP-08A — Android Firebase Core initialization

On 2026-12-24, a production-flavor debug APK `1.28.84+1` was built with explicitly enabled Firebase Core initialization and local ignored configuration. Before its installation, the isolated Android integration runner passed 4/4 and reported the personal package and captured database unchanged. An in-place update preserved user ID, first install time and the captured SQLite/sidecar snapshot. Cold launch returned `Status: ok` and `LaunchState: COLD`; the process log contained the Firebase initialization success marker and no fatal exception marker, and the Arabic welcome appeared. This is initialization evidence only: Google authentication, owner UID binding, Firestore security rules and production synchronization were not verified. No connectivity settings were changed. Later documentation-only versions are not phone-tested.

## IMP-08A — identity discovery and rules follow-up

`1.29.88+1` is a debug-only owner UID discovery APK built from commit `9584cc543d629ac48ec5c6fca6802bc26ee6b8a0`, using the explicit `THAWABITI_AUTH_DISCOVERY` flag and the production flavor. The APK identity and v2 signature were checked; its local ignored copy is `app/build/diagnostics/owner-uid-discovery-1.29.88.apk` (SHA-256 `64bdfb704e727ac977a4cc3df0d8a913ab8fc65b7aee41f7c6e911adb8754f7a`). This artifact replaces the normal entry point while installed and has not been run on the phone. Back up the currently installed APK, capture the production identity and local database state, update only with `adb install -r`, then restore the prior APK in place and recheck identity and data. Do not capture or print the displayed UID without the owner's permission.

Focused unit and widget tests exercised explicit discovery, sign-out, account mismatch, token-refresh failure, network failure, and hiding the UID on inactivity; these use synthetic gateways and do not establish real Google sign-in or token revocation. Flutter analysis passed and 206 Flutter tests passed before the final focused privacy recheck. The local Auth + Firestore Emulator test uses synthetic users to verify read-only owner access to the active generation and backup, denial of unauthorized users and staging reads, rejection of writes, and a synthetic generation change. The template denies all writes and has not been deployed. Real sign-in, explicit UID approval, secure owner/device binding, complete protocol and restoration rules, and production authorization are pending.

### IMP-08A — owner discovery on the physical phone, 2026-12-25

With explicit permission, the previously verified `1.29.88+1` discovery APK replaced the installed `1.28.84+1` in place, using a matching signing certificate. The owner selected a Google account and observed the UID screen, then explicitly approved that account and local capture of its UID. The diagnostic was opened again for capture; its UID is held in an ignored private file and is not published here. This establishes neither production device binding nor deployed rules.

The original APK was restored after each session. After the first restoration the captured package identity, version and SQLite/sidecar fingerprint matched. After the second restoration the package identity and version matched but the SQLite fingerprint differed; the cause and content impact are unknown. No conclusion about data integrity or loss follows from this comparison. Further phone writes are paused pending investigation; no production rules or data were changed.

Android logs show that the restored application was launched before the changed SQLite timestamp; this timing does not establish which data changed. The owner subsequently confirmed deliberately clearing application data and uninstalling the personal package. This session retained the APK but did not capture a backup of the SQLite contents; data restoration has not been demonstrated.

### AIM-03 — isolated Android workspace, 2026-12-25

On Redmi Note 8 Pro, `scripts/run_android_integration.py` ran `integration_test/local_workspace_phone_test.dart` using the isolated `com.saoudi.thawabiti.integration` flavor, version `1.30.121+1`: one test passed. It entered a synthetic Count total, closed and reopened a temporary SQLite file, and verified the total in Today and History. The personal package was absent before and after that run. This is automated synthetic evidence, not real personal-data acceptance, authentication, synchronization, or an offline test. The debug-only in-memory preview APK for `1.30.121+1` was installed separately after the test; its facts are temporary.

### AIM-03 — color/icon creation and adaptive glass verification, 2026-12-25

- `constants_management_test.dart` passed 13/13, covering color and icon selection during creation (Arabic RTL) and editing (without replacing criteria), plus persistence in SQLite and rendering via `ConstantIcon`.
- `display_preferences_test.dart` verified defaults, round-trip persistence for `GlassLevel` (`full`, `reduced`, `solid`), rapid writes, legacy JSON fallback without `'glass'`, and invalid values.
- `synthetic_settings_test.dart` verified immediate locale, theme and glass level switching, reopening persistence, isolated preference key, and absence of `BackdropFilter` in `Solid`.
- `glass_matrix_test.dart` verified `GlassTheme.lerp`/`copyWith`, all 12 combinations (`ar`/`en` × `Light`/`Dark` × `Full`/`Reduced`/`Solid`) across all four tabs of `LocalWorkspace` without mutating stored domain data, `System` theme following platform brightness, and narrow-viewport (`320×640`) `2×` text rendering without overflow after capping bar heights and scrolling the notice banner.
- Full `flutter analyze` found 0 issues, and full `flutter test --reporter=expanded` passed **255/255** VM tests.
- Pending on hardware: no Android phone was connected (`flutter devices` listed Linux and Chrome only), so `app/integration_test/constants_management_test.dart` and physical Redmi Note 8 Pro / Android 11 glass performance and visual checks (`SDD-04-O`/`SDD-04-P`) remain pending.

### IMP-08A / 08B / 08C — local cores, Noto fonts and TRSP v1 emulator, 2026-12-25

- **Local Noto fonts**: Bundled `NotoSansArabic-Variable.ttf`, `NotoSans-Variable.ttf`, `NotoSans-Italic-Variable.ttf` and Apache-2.0 `APACHE-2.0-LICENSE.txt` from local Fedora packages; verified `glass_matrix_test.dart`, `synthetic_settings_test.dart` and `local_preview_shell_test.dart` (11/11).
- **IMP-08A binding & gate**: `device_init_service_test.dart` and `main_test.dart` verified uninitialized/mismatch/clock-contradiction fail-closed gating, UID redaction, persistence across SQLite reopen, shared `device_id`/`current_generation` with `LocalOutbox`, and mounting `LocalWorkspace` only when `DeviceInitStatus.ready`.
- **TRSP v1 Firestore rules emulator**: `python3 scripts/firestore_trsp_rules_emulator_test.py` passed against local Auth + Firestore Standard emulators covering bootstrap, owner/other/anon isolation, atomic constant+criteria+op+tick, replay & no-op denials, impossible dates, monotonic `time_checkpoint`, constant tombstone anti-resurrection and cascade cleanup, `clock_probe` `REQUEST_TIME`, full `Restoring -> abort -> Restoring -> Switching -> promote -> inactive gen cleanup`, backup manifest lifecycle and `>256 KiB` chunk rejection. `prepare_firestore_rules_test.py` passed 2/2.
- **IMP-08B sync core**: `conflict_resolver_test.dart` and `sync_engine_test.dart` passed 5/5 covering all conflict policies (no timestamp LWW, no auto-addition), offline/quota pauses, `Sending` recovery, stale-generation quarantine, `min_available_revision` cursor floor, dependent conflict skipping, tombstone-first permanent deletion with partial cleanup reporting, and server-time checkpoint plausibility.
- **IMP-08C backup & restore core**: `backup_and_restore_test.dart` passed 4/4 covering UTC+01:00 export filename, `256 KiB` chunking/tamper detection, `AES-256-GCM + Argon2id` round-trip/wrong passphrase/ciphertext tampering, 80% threshold, weekly dedupe, retention planning, chunk-before-manifest deletion, FK orphan rejection in scratch SQLite, checkpoint-preserving external restore, and abort-safe staged historical cloud restore.
- **Full integration run**: `flutter analyze` found **0 issues**, and full `flutter test --reporter=expanded` passed **268/268** VM tests.
- **Still pending**: physical Android phone checks (`com.saoudi.thawabiti`), real Google Sign-In on device, owner-approved rules deployment, Argon2id device benchmark, and `IMP-10` acceptance (not started).

### Complete Cloud Integration — gap fixes, Firestore adapters and file picker, 2026-12-25

- **TRSP v1 rules & emulator regressions**: `python3 scripts/firestore_trsp_rules_emulator_test.py` passed after adding revision-qualified non-constant tombstone IDs (`daily_records`, `daily_excuses`, `criteria_versions`), verifying remove -> re-record -> remove of the same day within 90 days (with unversioned tombstone rejected), standalone `criteria_versions` `v2` cancel (`operation_type: 'cancel'`), and rejecting standalone `v1` deletion.
- **Mapping & store regressions**: `firestore_mapping_test.dart` passed covering canonical Firestore/tombstone IDs, standalone `criteria_versions` cancellation tombstones, and repeated same-day record deletion via `cid__date` keys.
- **Settings UI & file picker**: `backup_file_picker_and_settings_test.dart` passed verifying honest disabled cloud controls when unavailable, export cancellation, oversize import error, platform error handling, and full encrypted export -> import round-trip preserving closure boundaries.
- **Full verification**: `flutter analyze` found **0 issues**; full `flutter test --reporter=expanded` passed **270/271** (with the 1 test fixed to await real `Argon2id` completion) and the targeted re-run of `backup_file_picker_and_settings_test.dart` passed **1/1** (combined **271/271**).
- **Still pending on device/cloud**: real Google Sign-In on production package, live Firestore rules deployment (awaiting explicit owner approval), real Android SAF file picker interaction, and `IMP-10` remain pending.

### Production Readiness & Real Android Emulator Integration, 2026-12-25

- **Onboarding & setup UI**: `owner_setup_screen_test.dart` passed **3/3**, verifying empty-cloud bootstrap, unauthorized/offline/maintenance/stale-cursor rejections, retry UX, `onReady`, and narrow `320×640` Arabic RTL at `2×` text scale without overflow.
- **Settings/SAF error & conflict regression**: `backup_file_picker_and_settings_test.dart` passed, verifying our `Map<String, dynamic>` conflict resolution fix, disabled offline/unavailable controls, confirmation dialog before import, cancellation, `tooLarge`/`emptyFile`/`invalidEncoding`/`platformError`, wrong passphrase, corrupt envelope, and `onDataChanged` callback.
- **Real `cloud_firestore: 7.3.0` + `firebase_auth: 7.2.0` on Redmi Note 8 Pro (`79ofdilbz995kbir`, `com.saoudi.thawabiti.integration`)**: `integration_test/cloud_firestore_emulator_test.dart` passed **1/1** against local Auth + Firestore Standard emulators via `adb reverse` (`automaticHostMapping: false`, loopback-only `integration` network security config, `prod` untouched): unauthorized user denied (`SyncFailure.permissionDenied`), owner bootstrap & sync, idempotent retry (`cloud_revision == 1`), standalone future `criteria_versions` `v2` push & cancel, repeated same-day record delete -> re-record -> delete within 90 days, chunked backup, staged historical restore to `gen-2`, old-generation write rejection (`generationMismatch`), and archived constant distributed deletion + descendant cleanup. Personal package `com.saoudi.thawabiti` was absent before and after.
- **Real `Argon2id` production benchmark on Redmi Note 8 Pro / Android 11**: `Argon2Params.production()` (`19 MiB`, `2 iterations`, `parallelism 1`) completed in **`849 ms`**.
- **Physical management UI test**: `scripts/run_android_integration.py -d 79ofdilbz995kbir --target integration_test/constants_management_test.dart` passed **1/1**, creating a constant and reopening SQLite with durable outbox entry (`com.saoudi.thawabiti` absent before and after).
- **Full VM & prod APK (`1.30.134+1`)**: `flutter analyze` found **0 issues**; full `flutter test --reporter=expanded` passed **274/274**. `flutter build apk --debug --flavor prod` built `app-prod-debug.apk` (package `com.saoudi.thawabiti`, version `1.30.134`, `versionCode=1`, `minSdk=24`, default label `Thawabiti`, Arabic `ثوابتي`, v2 signature verified with matching SHA-256 `55787f49f6c58e5dee8319e1cbee67f2f11b8a381cad1698fa7483f9d304a12e`, APK SHA-256 `cf53eec03a67305076b648c7814b8e36b96d0a9961187d8748aace942e6d52f3`). Not installed on the phone pending explicit owner approval and Firestore rules deployment.

### Live Production Activation, Bug Fixes & Multi-Device Criteria Integrity, 2026-12-25

- **Live rules & phone activation (`1.30.137+1` → `1.30.141+1`)**:
  - `security/firestore_trsp_v1.rules.template` (`SHA-256: 1128822c58e0b35eab4586d3f29adb8d3e119bfaeea7796509b97a415e6f5320`) deployed to `thawabiti-personal` (`rulesets/6caf19de-52c5-4a14-a0b3-27c1eac445a6`, rendered remote SHA-256 `f330d0e47607679be25b99ee9a548c933f2553aa9a7a83af9f5b9e4b976e403c` exact match, UID never printed or committed). Rollback baseline remains `security/firestore_deny_baseline.rules`.
  - Pre-deploy isolated Android gates passed on `com.saoudi.thawabiti.integration`: `final_readiness_phone_test.dart` (`1/1`, `PHONE_EXPORT_ARGON2_MS=3526`) and `cloud_firestore_emulator_test.dart` (`1/1`, `ARGON2ID_PROD_MS=771`, and re-run after sync fixes: `1/1`, `ARGON2ID_PROD_MS=851`, `conflicts=0`, prod DB snapshot unchanged).
  - Live Google Sign-In, device initialization, `sync_state/current` bootstrap, weekly (`logical_week: 2026-12-19`) + manual cloud backups (`3` `Complete`), four main screens (`Today`, `Constants`, `History`, `Statistics`) + `Settings`, single synthetic constant (`MVP - اختبار ثوابتي`: start today, empty-name rejection, `Emerald`/`Book`/`MVP desc`, `v2` criteria `2 → 3`, `1 → 2` recording with activation confirmation, `test excuse` with completion priority, pause/resume/archive/reactivate, final archive with `tombstones: 0`), `Keep local` recovery of poisoned conflict rows, `Sync completed.` (`Pending: 0`, `Conflicts: 0`, `Last pulled revision: 16`), in-place upgrades (`1.30.137 → 138 → 140 → 141`, same `userId=10841`), and `am force-stop` + `am start` persistence (`4600ms`) verified on Redmi Note 8 Pro.
  - Real Android SAF export verified: `/storage/emulated/0/Download/Thawabiti/thawabiti-2026-12-25-1811.thawabiti` (`4734` bytes, `format_version: 1`, `schema_version: 1`, `specification_version: 4.0.0`, `Argon2id` `19456 KiB / 2 / 1`, `AES-256-GCM`, `ciphertext_b64: 4320`, `mac: 24`, `nonce: 16`, `salt: 24`, `payload_checksum: True`, zero plaintext leaks). Destructive restore on production was intentionally skipped.
- **Confirmed bugs fixed under AIM-02**:
  - `1.30.138+1` (`42ceddb`): `ConstantsManagement` `setState(() => ...)` returning `Future` causing false error snackbars.
  - `1.30.139+1` (`cbabc10`): `fact` payload mapping for `daily_records`/`daily_excuses`, local `entityKey` normalization, dependent `baseRevision` update in `SyncStore.markConfirmed`, preserving `localSequence` in `replaceWithConflictResolution`, and `pushCursor`/max-known-revision conflict handling.
  - `1.30.140+1` (`3dd41c2`): in-cycle `confirmedDeps` tracking in `SyncEngine` preventing sequential self-conflict.
  - `1.30.141+1` (`80bd8ae`): monotonic `daily_constants.last_version_no` guard in `SyncStore.applySafeRemoteChange` preventing regression on `nameVsCriteria` merges.
- **Multi-device `criteria_versions` & `removedVersion` fix (`1.30.142+1`)**:
  - `FirestoreCloudRepository.pullChanges` now fetches surviving `criteria_versions` (`criteriaList`) for `daily_constants` ops (`create`/`insert`/`initial`/`schedule`/`editFuture`/`update`), `applyMutation` executes a TRSP v1 standalone atomic tombstone+delete commit (`${opId}__cv`, `baseRevision`-checked) before updating `constants/{id}` on `daily_constants` `cancel` (`removedVersion > 1`), and `SyncStore.applySafeRemoteChange` upserts `criteriaList` while preserving monotonic `last_version_no`.
  - Verified against real local Firebase Auth + Firestore Emulator loaded with `security/firestore_trsp_v1.rules.template` (no rule changes, no production data): `test/features/sync/multidevice_criteria_sync_test.dart` passed `1/1` across 3 synthetic SQLite files (`deviceA`, `deviceB`, fresh `deviceC`): `create` (`v1`), `schedule` (`v2`), `record` + `excuse`, advance past `v2.effectiveAt`, `schedule` (`v3`), `cancel` (`v3` deleted with tombstone, historical `v1` and active `v2` preserved), `pause`, new-device full restore on `deviceC`, consistent `last_version_no == 3`, empty outboxes, and `0` conflicts.
- **Explicit deferred & remaining limits**:
  - **`IMP03-D01 — PENDING — DEFERRED TO IMP-10`** (real physical Android offline disconnect/reconnect check remains pending; Wi-Fi/hotspot were kept connected per project rules; automated `pausedOffline` logic is tested in VM only).
  - Non-blocking items: `release` uses debug signing key locally (create private release keystore before non-local distribution); combined invalid-input message doesn't isolate the empty field; TalkBack prefix `0, Completed cloud backups`; compiler warnings on lines `1047`/`1057` of approved rules template; Gradle/AGP/Kotlin/`firebase_core` KGP future warnings and GMS `Phenotype.API` / MediaTek `CtaUtils` info messages.
  - **Final phone update & owner acceptance (`1.30.142+1`, 2026-12-25):** Built `app-prod-debug.apk` from `1.30.142+1` (`b3a4cccb2c5e816d3fdf31f6575e16fd9e384d1e`, `SHA-256: 0855df0682c9f37234e35ef554d72594cfca21e4eeb2a284602a1f8c91b6ec85`, v2 signature `55787f49...` / `d7803b09...`) and installed in place via `adb install -r` (`userId=10841`, `firstInstallTime=2026-12-25 14:02:59`). Verified `Today`, `Settings -> Sync now` (`Sync completed.`, `Pending operations: 0`, `Conflicts: 0`, `Last pulled revision: 16`), exact SQLite ↔ Firestore parity (`constants=2`, `criteria_versions=3`, `daily_records=1`, `daily_excuses=1`, `lifecycle_transitions=7`, `time_checkpoint=1`, `sync_outbox=0`, `sync_operations=16`, `tombstones=0`, `last_version_no_invariants_broken=0`), and zero app exceptions. Owner formally accepted and closed `IMP-08A`, `IMP-08B`, `IMP-08C`, `AIM-03`, `IMP-09`, `M4`, and `M5` (**13/14 phases, 92.9%**; see [M4-M5-closure](../TODO/99_COMPLETED.md#m4-m5-closure)). `IMP-10` has not started and is not authorized; `IMP03-D01 — PENDING — DEFERRED TO IMP-10`.

### IMP-10 Final MVP Acceptance — Automated, Web & Isolated Android Checkpoint, 2026-12-25

- **Scope**: Authorized `IMP-10` verification started from repository `1.30.143+1` (`fa594277ab6f3bfd58dd94ef1ff8dfd6392e6b5b`) and installed phone `1.30.142+1` (`com.saoudi.thawabiti`, Redmi Note 8 Pro / Android 11, `79ofdilbz995kbir`). Zero `app/lib/` or `security/` changes; Firestore rules were not redeployed.
- **Security, Python, Rules & Git gate**: All 11 `scripts/*_test.py` suites passed (`agent_tools_test.py` 4, `check_commit_version_test.py` 11, `configure_firebase_android_test.py` 3, `context_test.py`, `firestore_emulator_smoke_test.py`, `firestore_owner_rules_emulator_test.py`, `firestore_trsp_rules_emulator_test.py`, `gemini_usage_test.py`, `prepare_firestore_rules_test.py` 2, `prompt_version_test.py` 9, `run_android_integration_test.py` 5). `git grep` tracked-repo scan for owner UID, `AIza`, and `PRIVATE KEY` returned 0 hits. `security/firestore_trsp_v1.rules.template` SHA-256 unchanged (`1128822c58e0b35eab4586d3f29adb8d3e119bfaeea7796509b97a415e6f5320`). `app/pubspec.yaml` free-only dependencies verified. `check_commit_version.py --history HEAD` passed (`154` commits, `0` invalid).
- **Isolated Android comprehensive acceptance (`com.saoudi.thawabiti.integration`)**: Added and ran `python3 scripts/run_android_integration.py -d 79ofdilbz995kbir --target integration_test/imp10_acceptance_phone_test.dart` → **1/1 passed** (`00:19 +1`, `Post-check PASSED: com.saoudi.thawabiti preserved unchanged`). Verified all 6 measurements, all 3 recurrences (`Daily`, `SpecificDays`, `WeeklyQuota`), exact conversions (`2 min = 120000 ms`, `1.5 L = 1500 mL`), abstinence pending/confirm, excuse priority, criteria transition `10 → 20`, historical correction with partial-day confirmation, mid-day pause preserving `day2` (`AC09`) + archive closing `day2` as `missed` (`AC11`) + `day2` excuse recalculating streak back to `1`, clock contradiction rollback (`IMP07-D01`), SQLite close/reopen, on-device `AES-256-GCM + Argon2id` (`Argon2Params.production()`) round-trip/wrong-passphrase/tamper rejection/in-memory restore validation, 12-combination UI matrix (`ar/en × Light/Dark × Full/Reduced/Solid`) + `System` theme + all 4 tabs at `320×640` with `2×` text scale (`0` exceptions, `0` `BackdropFilter` in `Solid`). Metrics: `IMP10_PHONE_METRICS combos=12 db_ms=1460 argon2_enc_ms=917 ui_matrix_ms=13298`.
- **Static analysis & VM test suite**: `flutter analyze --no-pub` → **0 issues** (`5.5s`); `flutter test --no-pub` → **`+289 ~1`** (`All tests passed!`; sole skipped test is `multidevice_criteria_sync_test.dart`, previously verified `1/1` against Firebase Emulator at `1.30.142+1`).
- **Web synthetic preview (`Chrome 159`)**:
  - `flutter build web --no-pub -t lib/local_ui_preview.dart` → `✓ Built build/web` (`104.4s`, Wasm dry run succeeded), `WEB_SECRET_OR_FIREBASE_LEAKS: []` (scanned `.js`, `.json`, `.html`, `.txt` for owner UID, `thawabiti-personal`, `AIza`).
  - `flutter test --no-pub --platform chrome test/features/daily_constants/services/statistics_test.dart test/features/daily_constants/screens/local_preview_shell_test.dart test/features/daily_constants/screens/today_overview_test.dart test/features/daily_constants/screens/statistics_overview_test.dart` → **17/17 passed** (`glass_matrix_test.dart` and `synthetic_settings_test.dart` import `package:drift/native.dart` and remain VM/Android-only).
- **Still pending before owner can close `IMP-10` / `M6`**:
  - **`IMP03-D01 — PENDING — DEFERRED`** — Real physical Android offline disconnect/reconnect check has NOT yet executed (Wi-Fi/hotspot stayed connected per rules; requires owner to provide a safe independent offline environment without affecting shared internet). Cannot be closed with simulation alone.

### IMP-10 Remaining Checks — AC01, AC12 & AC14 Assessment, 2026-12-25

- **`AC01` (timezone change locked to `UTC+01:00`)**:
  - Dart VM: `TZ=Asia/Tokyo` (`UTC+09:00`) and `TZ=America/New_York` (`UTC-05:00`) passed `logical_calendar_test.dart` (**8/8** each).
  - Live Android (`Redmi Note 8 Pro`, `com.saoudi.thawabiti` `1.30.142+1`): recorded original `Africa/Algiers` (`auto_time_zone=1`, `Fri Dec 25 19:13:55 CET 2026`), `time_checkpoint.accepted_through = 1798153200000` (`2026-12-25T00:00:00+01:00`), table counts `daily_constants=2, criteria_versions=3, daily_records=1, daily_excuses=1, lifecycle_transitions=7, sync_outbox=0`. Switched OS timezone to `Asia/Tokyo` (`Sat Dec 26 03:13:56 JST 2026` — next day/week), ran `am force-stop` + `am start -W` (`TotalTime: 7265`), confirmed identical checkpoint (`1798153200000` / `2026-12-25T00:00:00+01:00`) and counts (zero personal constant names read/printed), then restored `Africa/Algiers` (`auto_time_zone=1`, `Fri Dec 25 19:14:09 CET 2026`).
- **`AC12` (permanent deletion missing gaps, synthetic/emulator only — zero production deletion)**:
  - Added `AC12` test in `app/test/features/sync/sync_engine_test.dart` (`5/5` passed): offline refusal (`SyncFailure.networkUnavailable`, constant intact, zero tombstones), remote tx failure rollback (`SyncFailure.conflict`, constant intact, zero tombstones), post-commit cleanup interruption keeping local deletion + tombstone, resumed multi-batch descendant cleanup to `0`, and stale resurrection rejection (`SyncFailure.conflict`).
  - Targeted Firebase Auth + Firestore Emulator check (`security/firestore_trsp_v1.rules.template`, demo project `demo-thawabiti-ac12`, exited `0`): failed delete tx missing `state_tick` rejected (`403`, tombstone `404`, constant `200`); valid tombstone commit (`200`); partial cleanup batch 1 leaving `daily_excuses` pending (`200`); resumed cleanup batch 2 clearing `daily_excuses`/`lifecycle_transitions`/`constants` (`404` for all 5 entity/descendant docs, tombstone retained `200`); stale `daily_records`, `daily_excuses`, and `lifecycle_transitions` resurrection writes all rejected (`403`).
- **`AC14` (persistence, open failure & Schema 1 migration evaluation — no fake migration added)**:
  - Verified without changing `Schema 1`: `open_cases.dart` (failed commit rollback, unrecognized schemas `0/1/2` rejected with `StorageFailure.unsupportedSchema` without reset/downgrade, corrupt bytes intact with `StorageFailure.open`, missing FK rejected), `storage_startup_test.dart` (no ready screen/raw diagnostics on open failure), `storage_test.dart` & `imp10_acceptance_phone_test.dart`, and live `am force-stop`/`am start`.
  - **Explicit migration sub-clause assessment**: `Schema 1` is the only approved schema (`schemaVersion => 1`, `onUpgrade => throw StorageFailure.unsupportedSchema`); no prior production schema exists and no `Schema 2` is approved. Guard behavior is verified; actual `v1 → v2` data migration is **N/A pending a future approved Schema 2** (not marked PASS without owner decision). Real Android device reboot was also not executed to avoid interrupting shared connectivity/lock state.
- **Still pending**: **`IMP03-D01`** (real physical offline/reconnect test on `Redmi Note 8 Pro` — owner coordinating safe independent isolation; owner approved temporary reactivation and re-archiving of `MVP - اختبار ثوابتي`).

### IMP-10 Final Offline Acceptance — IMP03-D01, AC14 (Reboot & Schema 1 Decision), AC17 & AC18, 2026-12-25

- **Owner policy decision (`AC14`)**: Owner officially classified the actual schema migration sub-clause of `AC14` as **`N/A` in the current release** because `Schema 1` is the sole approved schema; future schema changes must run real migration tests. No fake migration was added.
- **Physical offline proof (`Redmi Note 8 Pro`, Android 11 / API 30, `com.saoudi.thawabiti` `1.30.142+1`, USB `adb` connected, laptop on independent internet)**:
  - `Fri Dec 25 21:20:27 CET 2026`: `Active default network: none`, `ping -c 2 -W 2 8.8.8.8` → `connect: Network is unreachable` (`exit 2`), `ping -c 2 -W 2 firestore.googleapis.com` → `ping: unknown host` (`exit 2`). *(Earlier attempt at `19:34` was rejected because `DJAWEB_91556` Wi-Fi was still `VALIDATED`.)*
- **Offline operations on synthetic `MVP - اختبار ثوابتي` only (personal data untouched)**:
  - Cold launch offline (`TotalTime: 4910 ms`); `Today` displayed `2026-12-25`, `3 / 2 times (≥)`, `150%`.
  - Reactivated (`lifecycle_transitions` #8 `active`, protected today's eligibility dialog confirmed) → incremented `+1` (`4 / 2 times (≥)`, `200%`, `Completed provisionally`) → corrected total to `1` (`1 / 2 times (≥)`, `50%`, **`Excused provisionally`** proving excuse priority offline) → updated excuse in `History` to `offline-excuse-test`.
  - `Settings` offline: `Pending`, `Pending operations: 4`, `Conflicts: 0`, `Last pulled revision: 16`, `Estimate unavailable (cannot read cloud metadata).` Pressing `Sync now` offline displayed **`Offline; local changes remain safely stored.`** without claiming cloud confirmation or dropping queued ops.
- **App restart & real Android device reboot while offline (`AC14` & `AC17`)**:
  - `am force-stop` + cold `am start` offline (`TotalTime: 4690 ms`): `Today` (`Excused provisionally`, `1 / 2`, `50%`), `Settings` (`Pending operations: 4`, `Conflicts: 0`, `Last pulled revision: 16`), and SQLite matched identically (`lifecycle_transitions=8` ending `(8, 'active')`, `daily_records=[('2026-12-25', 1)]`, `daily_excuses=[('2026-12-25', 'offline-excuse-test')]`, `sync_outbox` rows `17..20` all `Pending`: `[(17, lifecycle_transitions, insert), (18, daily_records, put, base_rev=14), (19, daily_records, put, base_rev=14), (20, daily_excuses, put, base_rev=10)]`).
  - Full owner-executed device reboot while still offline (`BOOT_COMPLETED: 1`, `UPTIME: 213.19s`, `Active default network: none`, `ping 8.8.8.8` → `Network is unreachable`, cold start `TotalTime: 4095 ms`): exact same `Today`, `Settings`, and SQLite rows `17..20` persisted intact (`AC14_DEVICE_REBOOT_OFFLINE_PASS`).
- **Reconnect, sync & final parity (`AC18`)**:
  - Reconnected `DJAWEB_91556` (`VALIDATED`, `ping firestore.googleapis.com` → `0% packet loss`). Tapped `Sync now`: all 4 queued ops (including sequential same-entity `18 → 19` exercising `confirmedDeps`) synced with zero conflicts/duplicates → `Sync completed.`, `Pending operations: 0`, `Conflicts: 0`, `Last pulled revision: 20`, `sync_outbox=[]`, `Spark 1 GiB ~0.0%`.
  - Re-archived `MVP - اختبار ثوابتي` (transition #9 `archived`, NO permanent deletion) and synced → **`FULL_PARITY_PASS`**:
    - UI: `Sync completed.`, `Pending operations: 0`, `Conflicts: 0`, `Last pulled revision: 21`.
    - SQLite ↔ Firestore (`thawabiti-personal`, `rev=21`): `daily_constants=2`, `criteria_versions=3`, `daily_records=1`, `daily_excuses=1`, `lifecycle_transitions=9`, `time_checkpoint=1`, `sync_outbox=0`, `sync_operations=21`, `tombstones=0`, `broken_invariants=0`.
    - Synthetic test constant state matched: `lc9=archived`, `rec=('2026-12-25', 1)`, `exc='offline-excuse-test'`.
- **Owner closure status**: **`IMP-10` · `M6` · `MVP` — COMPLETED — OWNER ACCEPTED (`14/14` — `100%`)** on 2026-12-25 (`yes` following `1.30.146+1` / `16bcfbbce0fb1ae57543c2742739a0c3420d0f3f`; see [M6-MVP-closure](../TODO/99_COMPLETED.md#m6-mvp-closure)). `IMP03-D01` is closed, verified, and owner accepted.
