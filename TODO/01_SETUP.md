# Setup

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

- [ ] Reverify ownership of `thawabiti-personal`, Spark and no linked billing. Stop if payment is required.
- [ ] Complete the read-only preflight: the active account is Owner, billing is disabled and unlinked, and no Firebase apps are listed. Firestore enumeration returned 403 API disabled; database absence and edition are unverified. Confirm the selected permanent database location is available before creation and confirm the actual owner UID before production access. See the IMP-08A preflight in [sync policy](../docs/10_SYNC_AND_BACKUP.md).
- [ ] The owner delegated the free location choice; `europe-west1` (Belgium) is the selected regional candidate, subject to confirming that no existing database or project location constraint prevents it. No location has been provisioned.
- [ ] Firestore API is disabled according to Service Usage; Cloud Asset Inventory database enumeration returned 403 PERMISSION_DENIED. The requirement to enumerate databases before cloud changes prevents enabling the API without a specific owner exception. A local Firestore emulator download was interrupted before completion; no Rules tests ran and no provisional rules were published.
- [ ] Create the single free Firestore database and verify Standard edition before Android registration.
- [ ] Register `com.saoudi.thawabiti`, configure and connect the Android Firebase client and verify successful initialization.
- [ ] Implement the approved authentication and security foundation, including Google Sign-In and owner-only access. Keep production Firebase off Web.
