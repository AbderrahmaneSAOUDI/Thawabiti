---
name: prepare-release
description: Load when preparing and verifying a local Android release APK.
---

# Prepare a local APK

1. Use the [version rule](../../rules/versioning.md) and the submission ID shared with Stop. Set BUILD first if the distribution requires a new Android version code. Preview the candidate and retain the ID for retries.
2. Run the [release checks](../verify-changes/SKILL.md). From `app/`, run `flutter build apk --release --build-name=MAJOR.MINOR.PATCH --build-number=BUILD` with the previewed values. Inspect the APK reported by Flutter with Android SDK `apkanalyzer manifest version-name APK_PATH` and `apkanalyzer manifest version-code APK_PATH`.
3. Update [the changelog](../../../CHANGELOG.md) once under the exact previewed version. After successful checks, run `complete REQUEST_ID --expect VERSION` with the version helper. If the preview went stale, preview again, rebuild, and correct the pending changelog entry before retrying. Reuse the same ID throughout.
4. Verify the actual pubspec line, changelog heading, and APK manifest agree. Derive the Git sequence with `python3 scripts/check_commit_version.py --next` and use `C<SEQUENCE> | vMAJOR.MINOR.PATCH: short description`, with the version from final `app/pubspec.yaml` excluding `+BUILD`. Follow the [Git workflow](../../rules/git-workflow.md#commit-message-format) for commit and upstream verification. Report the local APK path and outstanding device checks. A later Stop with the same ID reuses the completion receipt. If a delayed release retry finds that the request was already counted and the manifest has advanced, report the recorded release version and preserve the newer manifest.
