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

Owner authorization on 2026-12-22 covers foundation setup only.
The owner selected Android ID `com.saoudi.thawabiti` and Firebase project ID `thawabiti-personal`. Verify the project before binding the client.

- [x] Launch a centered Material 3 placeholder under Riverpod without cloud configuration. Check Arabic RTL by default and an immediate switch to English LTR.
- [x] Verify analysis, widget tests on the VM and Chrome, and the synthetic Web build.
- [x] Build the Android debug APK and verify its v2 signature, launcher, package ID and version 1.27.42+1.
- [x] Create the owner-approved Firebase project. Verify owner role, disabled and unlinked billing, and zero storage buckets. See [cloud evidence](../docs/10_SYNC_AND_BACKUP.md).
- [ ] Verify Firestore Standard before registering Android. The owner explicitly deferred database creation and Android registration. Keep Web disconnected.
- [x] Launch debug APK 1.27.42+1 on the physical Redmi Note 8 Pro running Android 11.
