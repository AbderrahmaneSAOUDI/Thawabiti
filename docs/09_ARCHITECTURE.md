# Code map

Android is the production target. Web is for synthetic preview only. In IMP-01, `main()` mounts a Riverpod `ProviderScope` before attempting optional Android initialization. The local UI never waits for Firebase. `ThawabitiApp` listens to the session locale and displays a centered Material 3 greeting.

[Daily Constants specification 4.0.0](03_DAILY_CONSTANTS.md) and [unified detailed design](17_DAILY_CONSTANTS_DETAILED_DESIGN.md) govern implementation. IMP-02 provides the domain. IMP-03 connects local Drift/SQLite storage on Android. Web remains synthetic. Production workflows and Firestore Standard synchronization via TRSP v1 are deferred.

| Repository path | Purpose |
| --- | --- |
| [AGENTS.md](../AGENTS.md) | Project constraints and starting point |
| [agents/](../agents/README.md) | Standalone project template, shared Codex and Gemini tools, installer and historical reference. |
| [lookup.py](../scripts/lookup.py) and [codex_usage.py](../scripts/codex_usage.py) | On-demand map search and aggregate local Codex measurements for completed turns rooted at this checkout. No stored index or background polling. |
| [Gemini CLI](../.gemini/settings.json) | [GEMINI.md](../GEMINI.md) imports shared instructions. Startup and resume use the same snapshot as Codex. Output threshold is 10,000 characters. [Usage](../scripts/gemini_usage.py) reads recent local project JSONL counters on demand. |
| [.codex/](../.codex/) | Project tool output limit and optional startup snapshot via [session_snapshot.py](../scripts/session_snapshot.py). Review in `/hooks`. No background service. |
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
| [app/lib/features/](../app/lib/features/) | Daily Constants models and feature placeholders (`dashboard`, `habits`, `smart_goals`, `capsules`, `progress`, `reflection`, `reports`, `settings`) |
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
- See [IMP-03](#imp-03) for Drift/SQLite. Firebase Auth, Google Sign-In and Firestore client access are deferred to IMP-08A/B, with backup and restore in IMP-08C. No speculative domain or repository types are needed here.

The IMP-08A local setup script `scripts/configure_firebase_android.py` validates a Firebase SDK configuration for the approved project and Android package and generates ignored native resources under the production flavor only, including the Web OAuth client ID when present and unambiguous. It prints no configuration values. The input and generated resources are not committed; integration flavor and Web do not inherit these resources. The production manifest removes Firebase's automatic initialization provider so the existing Dart bootstrap controls initialization. Opt-in Firebase Core initialization succeeded on Android `1.28.84+1`; owner authentication remains unverified.

Under AIM-03, `lib/local_ui_preview.dart` is a separate synthetic Web-only entry point. Its navigation shell shows the eligible daily/weekly overview and constant lifecycle states using `ScheduleResolver`, plus a synthetic statistics overview. A clock contradiction leaves the current lifecycle state unknown. History remains under construction. Preview language and theme preferences persist locally. It does not open SQLite or Firebase and is not the normal Android entry point. Recording, editing, production navigation and initialization gates remain outstanding.

`ConstantsManagement` is a production-oriented Flutter component accepting the existing `DailyConstantsService`: it reads stored constants and creates a daily boolean constant starting tomorrow, through the service and durable outbox. It is not mounted in the Android entry point: trusted owner binding and device initialization are not implemented. Other creation criteria, editing, lifecycle actions and navigation remain outstanding.

`security/firestore_deny_baseline.rules` is an unpublished fail-closed starting point: it denies all access, including the owner. `scripts/firestore_emulator_smoke_test.py` runs a local demo-project emulator and checks anonymous denial on state, generation and backup paths. This smoke test does not implement or verify owner access, the synchronization protocol or production security rules.

The separate `security/firestore_owner_readonly.rules.template` is a local test template, not a production ruleset: it permits only a supplied synthetic owner's reads of the active generation and backups, and denies all writes, staging reads and other identities. `scripts/firestore_owner_rules_emulator_test.py` uses the local Auth and Firestore emulators with synthetic identities and verifies these restrictions, including a simulated generation change. The template lacks synchronization, restoration and maintenance write rules, has no real owner UID, and must not be deployed as a completed implementation.

IMP-08A authentication work in progress provides an Android Google/Firebase gateway and a service that signs out after UID discovery, rejects a missing or mismatched caller-supplied approved UID, and signs out after failed sign-in. Before using a restored session for cloud access, the service forces a server token refresh and checks the current identity again. It signs out on an identity mismatch or non-network refresh failure; a network failure blocks cloud access without discarding the session. The separate debug-only `lib/owner_uid_discovery.dart` entry point requires the explicit `THAWABITI_AUTH_DISCOVERY` build flag: it lets the user select an account, displays its UID only on the phone, hides it when the app becomes inactive, signs out, and does not approve or store the UID. It is not the normal application entry point. These components do not establish the source of owner approval, secure Firestore or initialize a new device. No production cloud access may depend on this local comparison alone; owner-bound server rules and the explicitly approved UID remain mandatory.
- The [UI addendum](07_UI_DESIGN.md) assigns complete translations, settings, local preference persistence and Liquid Glass to IMP-09. Locale changes affect presentation only. User content stays untouched.

## IMP-02

The owner authorized the Pure Dart foundation only. The entry points are constructors and deterministic functions. At IMP-02 the IMP-01 greeting had no domain or storage dependency. Presentation and future data adapters depend on the domain. The domain uses Dart core and local Dart files only.

### Calendar and closure

[core/time](../app/lib/core/time/) holds the replaceable Clock, the calendar, recurrence configuration and local guard. Take one UTC epoch millisecond reading per operation. LogicalCalendar uses Gregorian UTC arithmetic shifted by a fixed hour, independent of device time zone and DST. Dates are canonical YYYY-MM-DD. A day spans 24 hours from midnight and a week spans 168 hours from Saturday. Both include their start and exclude their end. The logical date of weekStart identifies the week. nextSafeBoundary uses the **original** recurrence (V02), even on an unselected weekday. It chooses the next midnight for Daily or SpecificDays and the next Saturday for WeeklyQuota.

Under T04–T06, SDD-02-E, SDD-03-B and TRSP, the independent TimeCheckpoint (id 1) represents `accepted_through` as a **boundary instant** in UTC milliseconds. It is the latest accepted logical midnight (23:00 UTC the previous date). A period with end ≤ boundary stays closed. A reading equal to the boundary is consistent and belongs to the new day. A reading one millisecond earlier indicates a contradiction. TimeGuard returns the observed instant, the unchanged checkpoint and no trusted current instant in that case. Historical facts remain available for correction subject to their own rules. Operations needing current time must wait. A consistent reading initializes or advances the proposed boundary directly to that day's start, even after a long absence. It creates no daily facts. This detects neither every erroneous forward jump nor every rollback within a day.

IMP-03 must read and save the checkpoint atomically before exposing updated results. IMP-08B adds server confirmation and shared boundary validation. Local readings alone cannot establish distributed trust.

### Facts

IMP-02 reuses the existing [daily_constants/models](../app/lib/features/daily_constants/models/) path for immutable facts. The models omit current criteria, lifecycle snapshots, eligibility, results and statistics. The initial Active state is implicit. Non-eligibility has no obligation status.

Boolean uses a Dart bool (0/1 in storage). Missing records are absent. Count has a unit label, Duration uses integer milliseconds and Quantity uses an explicit fixed storage unit. SDD-02-C proposes an engineering ceiling of 2^53 − 1 for integer measurements on VM and JavaScript. IMP-02 tests representation and IMP-03 verifies the native storage path. Time compares one actual instant to a target minute in the same day. M06 opportunity and M07 eligibility checks that require history remain with later stages. Abstinence keeps violation and final confirmation independent.

| Source under `app/lib/` | Contract |
| --- | --- |
| [core/time/clock.dart](../app/lib/core/time/clock.dart) | `Clock` and `SystemClock` isolate the system reading. |
| [core/time/logical_calendar.dart](../app/lib/core/time/logical_calendar.dart) | `logicalDate`, `dayStart`, `dayEnd`, `weekStart`, `weekEnd`, `isDayClosed`, `isWeekClosed`, `nextSafeBoundary`. Dates round-trip exactly in years 0001–9999. |
| [core/time/mod_recurrence.dart](../app/lib/core/time/mod_recurrence.dart) | Daily, SpecificDays (mask 1–127, Saturday bit 0 through Friday bit 6) and WeeklyQuota (1–7). |
| [core/time/mod_time_checkpoint.dart](../app/lib/core/time/mod_time_checkpoint.dart) and [time_guard.dart](../app/lib/core/time/time_guard.dart) | `TimeGuard.check(observedAt, previous: checkpoint)` returns `checkpoint`, `hasContradiction`, `observedAt` and nullable `trustedNow`. Read closure from the returned TimeCheckpoint. |
| [s_local_today.dart](../app/lib/features/daily_constants/screens/s_local_today.dart) and [recording_writes.dart](../app/lib/features/daily_constants/repositories/recording_writes.dart) | `todayFacts` reads schedule, daily and weekly evaluations in one transaction at one clock instant; `LocalToday` is a read-only local component awaiting authorized Android entry. |
| [mod_daily_constant.dart](../app/lib/features/daily_constants/models/mod_daily_constant.dart) and [mod_criteria_version.dart](../app/lib/features/daily_constants/models/mod_criteria_version.dart) | DailyConstant contains its UUID, details, activation and an immutable CriteriaVersion history. Versions start at 1 with increasing effective times. The last issued number can exceed the last surviving number after cancellation. |
| [mod_measurement.dart](../app/lib/features/daily_constants/models/mod_measurement.dart) and [domain_validation.dart](../app/lib/features/daily_constants/models/domain_validation.dart) | AtLeast requires a positive target. AtMost and Exactly allow zero. TimeTarget accepts minutes 0–1439 except Before 00:00 and After 23:59. At covers [t, t + 60,000 ms), with Before and After on either side. |
| [mod_daily_record.dart](../app/lib/features/daily_constants/models/mod_daily_record.dart) and [mod_daily_excuse.dart](../app/lib/features/daily_constants/models/mod_daily_excuse.dart) | DailyRecord and DailyExcuse have separate (constant UUID, logical date) keys, original recording and last modification times. A Time event belongs to its day, follows or equals criteria effectiveness and cannot exceed the recording or correction instant. Final abstinence confirmation requires closure and can coexist with a violation. |
| [mod_lifecycle_transition.dart](../app/lib/features/daily_constants/models/mod_lifecycle_transition.dart) | LifecycleTransition carries the UUID, transition number, target, occurrence and optional reason independently of criteria. |

Callers must supply the original criteria. The constructors check individual facts and history structure. Persistence must enforce unique keys and ownership. Resolving the applicable version, protecting the activation day, deciding eligibility and evaluating results belong to later stages. [Tests and evidence](11_TESTING.md#imp-02) cover only this foundation.

## IMP-03

- [main.dart](../app/lib/main.dart) watches [repositoryProvider](../app/lib/features/daily_constants/repositories/repository_provider.dart) in the root scope. Opening, failure and the existing greeting have separate localized states. The scope disposes the shared connection. Database failures expose safe codes. Firebase remains optional and disabled by default.
- [open_native.dart](../app/lib/core/database/open_native.dart) opens one Android file using path_provider and Drift's background native executor. [open_preview.dart](../app/lib/core/database/open_preview.dart) keeps native imports off Web. The synthetic greeting needs no repository or browser storage. Tests inject a native executor directly. See [schema, path and migration](08_DATABASE.md#imp-03).
- [DailyConstantsRepository](../app/lib/features/daily_constants/repositories/daily_constants_repository.dart) reads an aggregate in one transaction, writes supplied domain facts with their outbox operations and exposes the atomic clock observation. The greeting does not initiate a time-dependent workflow. [Mapping](../app/lib/features/daily_constants/repositories/fact_mapping.dart) reuses the IMP-02 constructors. Neither the domain nor the widgets issue SQL.
- [Drift native](https://drift.simonbinder.eu/platforms/vm/) 2.36.0 resolves sqlite3 3.9.3 with bundled native assets. The tests also use sqlite3 directly to inspect failed creation independently. [path_provider](https://pub.dev/packages/path_provider) 2.1.7 locates private storage. The already locked uuid 4.6.0 supplies local identifiers. The Flutter SDK integration_test package is development-only.
- From `app/`, run `flutter pub get --enforce-lockfile`, `flutter gen-l10n` and `dart run build_runner build` before analysis, tests or builds. Repeat generation after editing [schema.drift](../app/lib/core/database/tables/schema.drift). [build.yaml](../app/build.yaml) configures drift_dev 2.36.0 with build_runner 2.17.2. The lockfile is tracked and generated `local_database.g.dart` is ignored.

## IMP-04

[DailyConstantsService](../app/lib/features/daily_constants/services/daily_constants_service.dart) accepts [typed changes](../app/lib/features/daily_constants/models/mod_constant_change.dart) carrying a stable operation ID. [dailyConstantsServiceProvider](../app/lib/features/daily_constants/repositories/repository_provider.dart) watches the shared repository and replaceable clock. Web preview has no native service. No editor or scheduling engine is mounted.

- Use `preview` for a read-only proposal. For a confirmed start today, pass that preview as `confirmed`. Save recomputes the proposal inside the [transaction](08_DATABASE.md#imp-04). A changed date, criteria or lost Time opportunity requires a fresh confirmation. The first target stays whole. Activity starts at save, including the remaining abstinence interval. A missing Time opportunity flags the first day and still allows creation.
- `createConstant` defaults to tomorrow at fixed UTC+01 midnight. Explicit future dates use their logical midnight. Before activation, `updateActivation` and `updateInitialCriteria` share UpdateInitial to move activation and edit v1 atomically. At activation, start editing ends. `updateDetails` preserves criteria in every lifecycle state. Omit optional patches to preserve values or use Field(null) to clear.
- `scheduleCriteriaChange` uses the old recurrence, including unselected days. Daily and SpecificDays switch tomorrow, WeeklyQuota next Saturday. A new midweek quota excludes earlier days. Only a day/week unit change previews a new streak segment. `editCriteriaChange` preserves the pending number, creation time and boundary. `cancelCriteriaChange` removes only that pending row and retains the high-water mark. Both require its exact number and a save strictly before effect.
- For cancellation, compare the pending version's fixed effective time across previews. The cancellation itself is immediate. Its receipt records the actual save time in `savedAt` and leaves `effectiveAt` null. Crossing a target minute for unchanged active criteria has no bearing on cancellation.
- Future product UI flows must show the impact on target, unit, schedule, quota and streak before confirmation under V04 and SDD-04-E. Pass the displayed preview with the request and obtain fresh confirmation after a stale preview.
- `constant` and `constants` return ordered version histories. Supply one instant to `initialBefore`, `effectiveAt` and `futureAt`. Intervals include their start and exclude the next start. No activation job runs. Reading after a late open leaves history intact.
- ChangeFailure distinguishes invalid, unchanged, missing, stale, conflicting and time-dependent requests. StorageFailure isolates persistence errors. A known clock contradiction suspends writes that require a valid timestamp, including updated_at for details. Reads and matching retries remain available. No synthetic time or server trust is introduced.

### Local UI integration (AIM-03)

`LocalWorkspace` composes the local service-backed today, management, dated history and derived statistics screens. Its statistics use one clock observation and one SQLite transaction for all constants. `LocalHistory` resolves eligibility and reads each selected date using the original criteria, then delegates corrections, excuses and final abstinence confirmation to existing transactional service methods. `ConstantsManagement` supports choosing color and icon keys during creation and editing through the shared `ConstantAppearanceFields` widget, and displays them via `ConstantIcon` in Management, Today and History.

Adaptive Liquid Glass presentation (`SDD-04-J/N/O`) lives in `app/lib/core/preferences/display_preferences.dart` (`GlassLevel`: `full`, `reduced`, `solid`), `app/lib/core/theme/glass_theme.dart` (`GlassTheme` extension and `buildThawabitiTheme`), and `app/lib/shared/widgets/c_glass_surface.dart` (`GlassBackdrop`, `GlassSurface`, `GlassCard`, `GlassAppBar`, `GlassNavigationBar`, `GlassLevelMenu`). `Solid` omits `BackdropFilter` entirely. All local screens (`LocalWorkspace`, `ConstantsManagement`, `TodayOverview`, `LocalHistory`, `StatisticsOverview`, `LocalPreviewShell`) and both synthetic entry points (`local_synthetic.dart` and `local_ui_preview.dart`) consume these shared components while preserving separate preference keys and keeping `main.dart` gated behind device initialization and owner binding. Local Noto Sans Arabic and Noto Sans font assets are not yet bundled. The separate `local_synthetic.dart` debug-only Android entry opens an in-memory database; it does not open the personal database, enable Firebase or bypass the production initialization gate. Data in that preview is temporary. Production Android integration remains pending.

### Launcher and preview assets

The owner supplied the [source PNGs](../app/assets/logo/) for build-time use. The [Android manifest](../app/android/app/src/main/AndroidManifest.xml) selects standard and round mipmaps. API 26+ resolves both through [adaptive resources](../app/android/app/src/main/res/mipmap-anydpi-v26/) with a shared foreground and background. The [preview manifest](../app/web/manifest.json) and [HTML](../app/web/index.html) reference static Web icons. See the [asset mapping](07_UI_DESIGN.md#سجل-تنفيذ-الأيقونات--2026-12-23).

## IMP-05

Under the owner's IMP-05 authorization, [ScheduleResolver](../app/lib/features/daily_constants/services/schedule_resolver.dart) binds one immutable constant history and ordered transitions to a single TimeGuard observation. resolveCriteria uses the original effective interval. resolveLifecycle orders equal instants by transition number. ScheduledDay keeps management state separate from eligibility at midnight or activation. A pause one millisecond later preserves today. A return one millisecond later cannot restore a day that started paused. TimeTarget tests opportunity from that original start even after the deadline passes.

ScheduledWeek groups seven dates by constant and Saturday. Only quota dates belong to its original weekly version. Structural eligibility excludes neither saved excuses nor records. previewSchedule projects a bounded future range from existing facts without observing the clock. No evaluation, lifecycle mutations or persistent obligations.

The shared repository reads parents, versions and transitions in batches with observe inside one transaction. scheduleProvider publishes only after commit, refreshes on resume, successful management writes and the next foreground boundary, and discards invalidated reads. A contradiction leaves closed history readable and suspends current results. Web preview has no native repository.


IMP-05 is [owner accepted](../TODO/99_COMPLETED.md#imp05-closure). Derived eligibility and obligations are not stored as independent data. Completion evaluation, weekly quota evaluation and actual completion recording remain outside this phase. Schema 1 and its nine tables remain unchanged.

## IMP-06 — implementation and verification in progress

`CompletionEvaluator` derives eligible daily results and numeric progress from the original scheduled day, record and excuse. `WeeklyQuotaEvaluator` derives the original Saturday week without storing an obligation. Open results have no official credit; quota days are not independent official units. `DailyConstantsService` exposes recording and evaluation through `DailyConstantsRepository`. A single outer SQLite transaction observes and saves the clock boundary, reloads the parent, history, lifecycle and fact, validates the request and commits the fact and outbox entry before returning. Stable request IDs support safe retries; first-day quantitative and Boolean recording requires an explicit acknowledgment. The operation uses existing schema 1 and its nine tables. Historical correction/removal and lifecycle workflows remain in IMP-07; there is no new UI or cloud configuration.

The owner accepted IMP-06 and IMP06-R01 and closed M2; see the [acceptance matrix](../TODO/IMP06_ACCEPTANCE_MATRIX.md) and [decision](../TODO/99_COMPLETED.md#imp06-closure).

### IMP06-R01 — exact input conversion

The owner authorized on 2026-12-23 the compatible Quantity pairs `mL`/`L` and `m`/`km`, in both directions. Duration supports `ms`, `min`, `h`. Decimal input is parsed as text using integer arithmetic, and must be exactly representable in the original criteria storage unit; other Quantity units remain valid when input and storage match. No storage unit, historical fact or schema is changed. The weekly evaluator also distinguishes future weeks from current and closed weeks using the same trusted reference time.

## IMP-07 — in progress

Lifecycle transitions, historical fact corrections and removals use local transactions and the outbox. IMP07-D01 suspends timestamp-dependent writes during a known clock contradiction without reopening closed periods. The local cascade component requires an archived constant and a persisted tombstone for the current generation; it deletes exclusive domain children in one transaction and preserves technical tables. It is not a user deletion flow: IMP-08B must verify and persist the remote commitment and implement the remaining L05 protocol. Verification and acceptance remain incomplete.

## IMP-08 — initial work

The `statistics.dart` accumulator derives rates and unit-separated streaks from an ordered sequence. The repository constructs closed daily and weekly obligations from the original criteria, lifecycle, records and excuses in a local transaction. Per-constant statistics and the equal-weight overall rate are exposed through the service; the overall calculation uses one snapshot and one clock reading. The measurement report retains each eligible day's original criteria and record, separates saved and effective excuses, assigns final weekly results to Friday, and exposes open weekly progress separately. Known clock contradictions suspend these queries. Additional edge cases and AC11 verification remain outstanding; this is not complete statistics acceptance.
