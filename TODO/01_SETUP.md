# Setup

- [x] Batch Git manifest and subject reads while retaining all per-commit checks.
- [x] Reduce Codex context and verify bounded check output and startup snapshot.
- [x] Bound map searches and measure per-turn Codex usage from local project records.
- [x] Share bounded retrieval and verification with Gemini CLI, test startup and project-only usage metrics.
- [x] Package portable Codex and Gemini instructions, tools, original references and Arabic guide under agents/. Verify fresh installs and collisions.
- [ ] Owner review of project SessionStart in Codex `/hooks` and live verification at next startup. Independent of the Antigravity Stop handler.
- [x] Verify Flutter SDK (`3.47.9`), Dart (`3.13.7`), and Android SDK (`36.0.0`) on Fedora Linux.
- [x] Initialize the Flutter project inside `app/` (`--platforms=web,android`) with a minimal centered `Hello World` screen and remove the default counter sample code and test.
- [x] Create the complete repository and placeholder feature directory structure (`docs/13_PROJECT_STRUCTURE.md`, `design/`, `scripts/`, `app/lib/`, `app/test/`, `app/integration_test/`, `app/assets/`).
- [x] Verify `flutter pub get`, `flutter analyze`, `flutter build web`, `flutter build apk --debug`, and temporary widget test rendering of `Hello World`.
- [x] Record the prompt-based application version (`1.2.1+1`) in `app/pubspec.yaml` using `scripts/prompt_version.py`.
- [x] Verify Flutter 3.47.9 and Dart 3.13.7 on Windows 11, with Flutter on the user PATH and `flutter analyze` reporting no issues.
- [x] Verify that ADB recognizes and authorizes a physical Android phone on Windows 11.
- [x] Install the debug APK on a Redmi Note 8 Pro (Android 11) and verify the `Hello World` screen.
- [x] Verify the Android debug APK build and signature on Windows 11 using Android command-line tools, OpenJDK 17, and Android NDK 28.2.13676358.
- [ ] Activate the Antigravity Stop handler when a verified per-submission completion ID contract is available (`app/pubspec.yaml` is now present). Follow the [activation and replay checks](../.agents/rules/versioning.md#activate-in-antigravity).

## IMP-01

[COMPLETED on 2026-12-22](99_COMPLETED.md#imp-01-closure). Owner authorization covers foundation setup only.
The owner selected Android ID `com.saoudi.thawabiti` and Firebase project ID `thawabiti-personal`. Keep Firebase initialization disabled by default and Web synthetic.

- [x] Launch a centered Material 3 placeholder under Riverpod without cloud configuration. Check Arabic RTL by default and an immediate switch to English LTR.
- [x] Verify analysis, widget tests on the VM and Chrome, and the synthetic Web build.
- [x] Build the Android debug APK and verify its v2 signature, launcher, package ID and version 1.27.42+1.
- [x] Create the owner-approved Firebase project. Verify owner role, disabled and unlinked billing, and zero storage buckets. See [cloud evidence](../docs/10_SYNC_AND_BACKUP.md).
- [x] Owner-performed physical verification of debug APK 1.27.42+1 on Redmi Note 8 Pro, Android 11. All six passed (installation, crash-free launch, Arabic greeting, RTL, close and reopen, airplane-mode launch).
- [x] Track `app/pubspec.lock` and reproduce the existing resolution on Fedora with `flutter pub get` and `flutter pub get --enforce-lockfile`. The lockfile remained byte-identical.
- [x] Verify 1.27.44+1 analysis, VM and Chrome tests, Web build and debug APK. Android tools confirmed the default and Arabic launcher resources, package, version, activity and v2 signature. See [build evidence](99_COMPLETED.md#imp-01-final).
- [x] On 2026-12-22 the project owner verified the corrected 1.27.44+1 Debug APK on the physical Redmi Note 8 Pro running Android 11. [PASSED — 7/7](../docs/11_TESTING.md#imp-01), including airplane mode with Wi-Fi off and the launcher name for the Android system language.

## IMP-08A

Authorized as AIM-01-B after [M3 closure](99_COMPLETED.md#m3-closure). These tasks do not block IMP-01.

- [x] Reverified the active account's Owner role and no linked or enabled billing before and after database creation; Spark label was not read directly. No payment requested.
- [x] Completed the ownership, billing, app inventory and database inventory preflight after the IMP08A-D01 exception; the initial 403 API-disabled result was superseded by a successful complete inventory. See the [sync policy record](../docs/10_SYNC_AND_BACKUP.md).
- [x] The owner delegated the location choice; `europe-west1` (Belgium) was selected and verified for the newly created free database.
- [x] IMP08A-D01 explicitly authorized enabling only Firestore API before enumeration. The completed Firestore inventory contained no database; no permission error was interpreted as an empty result.
- [x] Created and re-enumerated the single `(default)` Firestore Native Standard database in `europe-west1`, with `freeTier=true` and PITR disabled. Billing remained disabled and unlinked. An unauthenticated read returned 403, which is not a substitute for security rules testing.
- [ ] Complete Firestore Rules implementation and protocol/restoration tests. TRSP v1 template (`security/firestore_trsp_v1.rules.template`, SHA-256 `1128822c58e0b35eab4586d3f29adb8d3e119bfaeea7796509b97a415e6f5320`) now closes repeated same-day deletion within 90 days, standalone cancelled future `criteria_versions` deletion (`version_no > 1`), and optional immutable `logical_week` on weekly backups, and passed local Auth + Firestore Emulator regression tests (`scripts/firestore_trsp_rules_emulator_test.py`) including stale `Preparing -> Failed -> delete`. The consolidated live activation approval package is in `security/README.md`; production rules deployment and owner acceptance remain pending explicit approval.
- [ ] Complete Android authentication without connecting integration or Web to production. `com.saoudi.thawabiti` was registered once and its debug SHA-1 verified. Opt-in Firebase Core initialization succeeded on the physical phone with `1.28.84+1`, preserving the installation identity and captured database state. `DeviceInitService`, `OwnerBinding`, fail-closed atomic two-phase `DeviceOnboardingService` (`db.transaction(applyValidatedSnapshot + beginInitialization)` -> sync -> `markInitialized`), and strict `THAWABITI_FIREBASE_CONFIGURED` gating in `cloud_providers.dart` and `GoogleFirebaseGateway` are implemented and tested locally (`284/284`). Live read-only `firebase` CLI confirmed `thawabiti-personal`, `(default)` Firestore (`FIRESTORE_NATIVE`, `STANDARD`, `europe-west1`, `freeTier: true`, PITR disabled), and sole Android app `com.saoudi.thawabiti`. Isolated phone install, live billing proof, rules deploy, and live activation await owner action/approval.
- [ ] Complete authentication and security: an Android Google/Firebase sign-in gateway, opt-in debug-only private UID discovery screen and session refresh/UID checks have synthetic tests; discovery signs out and never adopts an owner automatically. This is not server-side authorization. Real Google sign-in, explicit owner UID approval, device initialization, Firebase Auth integration tests and owner-bound Firestore Rules remain pending. Keep production Firebase off Web.
- [ ] On 2026-12-25 the owner selected and approved the Google account on the physical phone; the UID was captured privately for the owner binding. The diagnostic APK was restored to `1.28.84+1`, with package identity unchanged. The SQLite file fingerprint differed after the second diagnostic session; its cause and content impact are unverified. Afterward the owner confirmed deliberately clearing app data and uninstalling it. No SQLite backup was captured by this session; do not claim restoration. Device binding, full authentication/security gates and production rules remain pending.
