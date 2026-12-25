# Firestore Security Rules — Owner Live Activation Approval Package

**Status:** UNPUBLISHED PROTOTYPE TEMPLATE — **Owner review and explicit approval required before deploying to `thawabiti-personal` or running live cloud operations.**

## 1. Final Rules & Hash
- `firestore_deny_baseline.rules` — fail-closed rollback baseline (denies all access).
- `firestore_owner_readonly.rules.template` — earlier read-only template kept for reference.
- `firestore_trsp_v1.rules.template` — final TRSP v1 rules template (`__APPROVED_OWNER_UID__` placeholder):
  - **SHA-256:** `1128822c58e0b35eab4586d3f29adb8d3e119bfaeea7796509b97a415e6f5320`
  - Includes optional immutable `logical_week` (`YYYY-MM-DD`, real calendar date check via `logicalDateStartMs`, weekly backups only) and preserves `Preparing|Uploading|Verifying -> Failed -> delete` cleanup lifecycle.

## 2. Target Firebase Project & Zero-Cost Confirmation
- **Project ID:** `thawabiti-personal` (`879152017779`)
- **Database (live `firebase` CLI read-only verified 2026-12-25):** `(default)` `FIRESTORE_NATIVE`, `STANDARD`, location `europe-west1`, `freeTier: true`, `POINT_IN_TIME_RECOVERY_DISABLED`, `DELETE_PROTECTION_DISABLED`.
- **Registered Android App (live `firebase` CLI read-only verified 2026-12-25):** Sole app `Thawabiti Android` (`com.saoudi.thawabiti`), debug SHA-1 `d7803b09cf53fe8e90ddb939893970c92df86a7e` (matches local APK signer).
- **Billing / Plan:** Verified at provisioning as `billingEnabled=false` (unlinked, zero storage buckets, Spark-only). Firebase CLI does not expose `billingEnabled` (and `gcloud` is intentionally not installed); owner to confirm **Spark Plan / no linked billing account** at `https://console.firebase.google.com/project/thawabiti-personal/usage/details` before rules deployment.
- **Approved Owner Identity:** Private local file `.agents/state/approved-owner-firebase-uid` is present (`mode 0600`, `28` bytes, gitignored, never printed or committed). Re-approval of the already approved Google account is **not** requested.

## 3. Verified Security & Quality Results
- `python3 scripts/firestore_trsp_rules_emulator_test.py` — **EXIT 0** (last run on `1.30.135+1`; rules template SHA-256 unchanged at `1128822c58e0b35eab4586d3f29adb8d3e119bfaeea7796509b97a415e6f5320`, synthetic `demo-thawabiti` identities only):
  - Owner-only access (`request.auth.uid == __APPROVED_OWNER_UID__`); unauthorized/anonymous callers denied (HTTP 403).
  - `sync_state/current` bootstrap (`cloud_revision == 0`, schema/protocol `1`, `Idle`), monotonic revisions, no delete, strict restore state machine (`Idle -> Restoring -> Switching -> Idle`, plus abort to `Idle`).
  - Atomic active writes requiring a NEW `sync_operations/{opId}` doc + `sync_state/current.cloud_revision == old + 1`; replays and op-less writes denied.
  - Strict `schema.drift` validation: UUID format, safe integer ceiling (`2^53 - 1`), UTC+01:00 bounds, impossible dates rejected (`2026-02-30`), monotonic `time_checkpoint`, no checkpoint deletion.
  - Permanent `daily_constants` tombstones blocking resurrection while allowing cascade cleanup; revision-qualified tombstones for repeated same-day removal within 90 days; standalone cancelled future `criteria_versions` (`v > 1`) delete with `v1` protected.
  - `clock_probe` enforces `server_time == request.time`.
  - Backup lifecycle (`Preparing -> Uploading -> Verifying -> Complete|Failed -> Deleting`), `logical_week` validation & immutability, `Preparing -> Deleting` rejected, `Preparing -> Failed -> delete` allowed, `<= 256 KiB` chunk cap (`data.size() <= 350000`), chunk-before-manifest delete.
  - Lookup budget: `<= 7` unique lookups per single-doc eval (limit 10), `<= 7` per 4-doc atomic batch (limit 20).
- `flutter analyze` — **0 issues**.
- `flutter test --reporter=expanded` — **284/284 passed** (latest run on `1.30.137+1`; adds atomic SQLite rollback test proving `applyValidatedSnapshot` + `beginInitialization` revert completely together on failure, plus crash-safe two-phase init, `ownerMismatch` enforced before readiness, resume without duplicate ops, strict `sourceGeneration`/`sourceRevision` verification, existing local data/outbox overwrite protection, `BackupService` concurrency lock, and fail-closed `THAWABITI_FIREBASE_CONFIGURED` guard even if `Firebase.apps` is pre-populated).
- Isolated Android integration run (`1.30.136+1`, phone `79ofdilbz995kbir` connected, `com.saoudi.thawabiti` NOT installed before/after):
  - `assembleIntegrationDebug` built cleanly (`43.5s`), **blocked at install** by MIUI USB dialog (`Failure [INSTALL_FAILED_USER_RESTRICTED: Install canceled by user]`). `Post-check PASSED`. Re-run `python3 scripts/run_android_integration.py -d 79ofdilbz995kbir --target integration_test/final_readiness_phone_test.dart` while keeping the phone unlocked and accepting the USB install prompt.
  - Earlier verified isolated Android run (`1.30.134+1`, Redmi Note 8 Pro): `cloud_firestore_emulator_test.dart` passed `1/1`, `constants_management_test.dart` passed `1/1`, `Argon2id` production benchmark `849 ms`.

## 4. Verified Production APK (Default Safe Build — Firebase Opt-In Off)
- **File:** `app/build/app/outputs/flutter-apk/app-prod-debug.apk`
- **Package / Version:** `com.saoudi.thawabiti`, `1.30.136+1` (`versionCode=1`, `versionName=1.30.136`)
- **SDKs:** `minSdk=24`, `targetSdk=36`, activity `com.saoudi.thawabiti.MainActivity`
- **Signature:** APK Signature Scheme v2 verified (`true`), `CN=Android Debug` (unchanged from prior builds so updates preserve data)
  - Signer SHA-256: `55787f49f6c58e5dee8319e1cbee67f2f11b8a381cad1698fa7483f9d304a12e`
  - Signer SHA-1: `d7803b09cf53fe8e90ddb939893970c92df86a7e`
- **APK SHA-256:** `0adc3e9e171663317270906a6c55f2c4053d51aefb30fdfc216ef01c05d789e4`
- Note: This build keeps `THAWABITI_FIREBASE_CONFIGURED` unset and embeds **no** owner UID or secrets. To enable live Firebase after rules approval, build locally with `--dart-define=THAWABITI_FIREBASE_CONFIGURED=true` and `--dart-define=THAWABITI_APPROVED_OWNER_UID="$(cat .agents/state/approved-owner-firebase-uid)"` without committing or printing the UID.

## 5. Known Boundaries
- Preventing reuse of a cancelled `criteria_versions.version_no` is client-enforced via monotonic `daily_constants.last_version_no`.
- Backup manifest deletion cannot count remaining subcollection docs; the client deletes all chunks first.
- Spark offers no free authoritative total-DB-size API; `BackupService.estimateStorageUsage` sums backup manifest `totalBytes` plus local snapshot bytes against `1 GiB` and returns `null` when cloud metadata cannot be read (never fakes `0`).
- Debug signing is currently configured for both `debug` and `release` in `app/android/app/build.gradle.kts`; keep this key for seamless local upgrades and configure a private release keystore only before non-debug distribution.
- During onboarding, `SyncCycleStatus.hasConflicts` marks readiness **only** when `lastRevision >= cloudRevision` and `serverTimePlausible != false`, leaving conflicts durably recorded in `sync_outbox` so the user can resolve them inside `CloudBackupSettings` instead of getting trapped on `OwnerSetupScreen`.

## 6. Safe Deployment & Installation Steps (After Explicit Owner Approval Only)
1. Re-verify `thawabiti-personal` billing status is disabled/unlinked and no paid APIs are enabled.
2. Render the ignored local rules file without printing the UID:
   ```bash
   python3 scripts/prepare_firestore_rules.py
   ```
3. Inspect `security/firestore.rules.local` locally (never commit; `.gitignore` excludes it) and verify template hash matches `1128822c58e0b35eab4586d3f29adb8d3e119bfaeea7796509b97a415e6f5320`.
4. Deploy **only** Firestore rules to `thawabiti-personal` using Firebase CLI.
5. Before installing on the physical phone, export any personal encrypted backup (if data exists) and verify signer SHA-256 matches `55787f49...` so existing app data is never wiped.
6. Build the live opt-in APK locally with the private UID file (never echoed) and install with `adb install -r` (without uninstalling or clearing app data) while approving the MIUI USB install prompt.
7. Sign in with the already approved Google account, confirm onboarding completes and loads existing cloud state, verify offline launch, and create one encrypted external `.thawabiti` backup.

## 7. Rollback Plan
- **Rules rollback:** Deploy `security/firestore_deny_baseline.rules` to `thawabiti-personal` immediately to fail closed against all cloud reads/writes while preserving local SQLite data and pending outbox edits.
- **App rollback:** Re-install the prior matching-signer APK (`adb install -r`) without clearing data; local SQLite Schema 1 remains intact.
- **Mid-restore rollback:** Use `abortRestore` to transition `Restoring -> Idle` and leave the prior `active_generation` untouched.

## 8. Exact Actions Required from the Owner
1. Re-confirm `billingEnabled=false` in `thawabiti-personal` Console and approve deploying `security/firestore_trsp_v1.rules.template` (SHA-256 `1128822c58e0b35eab4586d3f29adb8d3e119bfaeea7796509b97a415e6f5320`).
2. Keep the physical phone (`79ofdilbz995kbir`) unlocked and approve the MIUI "Install via USB" prompt to run `integration_test/final_readiness_phone_test.dart` (plus manual Android SAF picker check) inside `com.saoudi.thawabiti.integration`.
3. Authorize building/installing the opt-in live `com.saoudi.thawabiti` APK on the phone and performing the first live Google Sign-In & device initialization using the already approved Google account.
4. Decide whether to record formal owner acceptance for `AIM-03` / `IMP-09` after physical verification.
