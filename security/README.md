# Firestore Security Rules — Review & Deployment Package

**Status:** UNPUBLISHED PROTOTYPE TEMPLATE — **Owner review and explicit approval required before deploying to `thawabiti-personal`.**

## Files
- `firestore_deny_baseline.rules` — fail-closed baseline (denies all access).
- `firestore_owner_readonly.rules.template` — earlier read-only template kept for reference.
- `firestore_trsp_v1.rules.template` — complete TRSP v1 rules template using `__APPROVED_OWNER_UID__` placeholder.

## Security Guarantees Verified in Local Emulators
Run:
```bash
python3 scripts/firestore_trsp_rules_emulator_test.py
```
Verified against local Firebase Auth + Firestore Standard emulators (`demo-thawabiti`, synthetic identities only):
- Owner-only access (`request.auth.uid == __APPROVED_OWNER_UID__`); other signed-in users and anonymous callers receive HTTP 403.
- `sync_state/current` bootstrap (`cloud_revision == 0`, schema/protocol `1`, `Idle`), monotonic revisions, no delete, and strict restore state machine (`Idle -> Restoring -> Switching -> Idle`, plus abort back to `Idle`).
- Atomic active writes requiring a NEW `sync_operations/{opId}` doc + `sync_state/current.cloud_revision == old + 1`; replays and op-less writes denied.
- Strict `schema.drift` validation: UUID format, safe integer ceiling (`2^53 - 1`), UTC+01:00 bounds, impossible dates rejected (e.g. `2026-02-30`), monotonic `time_checkpoint`, no checkpoint deletion in active/staging.
- Permanent `daily_constants` tombstones (`daily_constants__{constant_id}`) blocking resurrection and deletion, while allowing cascade cleanup.
- Revision-qualified tombstones (`{entity_type}__{doc_id}__{deletion_revision}`) supporting repeated same-day removal after re-recording within 90 days (unversioned tombstones denied).
- Standalone future `criteria_versions` (`version_no > 1`) cancellation via `cancel`/`delete` op + revision-qualified tombstone; initial `v1` standalone delete denied.
- `clock_probe` enforces `server_time == request.time`.
- Backup lifecycle (`Preparing -> Uploading -> Verifying -> Complete|Failed -> Deleting`), `<= 256 KiB` chunk size cap (`data.size() <= 350000`), and chunk-before-manifest deletion.
- Lookup budget: `<= 7` unique lookups per single-doc eval (limit 10), `<= 7` unique per 4-doc atomic batch (limit 20).

## Known Boundaries
- Preventing reuse of a cancelled `criteria_versions.version_no` is client-enforced via monotonic `daily_constants.last_version_no` (Firestore Rules cannot scan arbitrary past revision-qualified tombstones).
- Backup manifest deletion cannot count remaining subcollection docs; the client deletes all chunks first.
- Zero billing / Spark only (`europe-west1`, `(default)` Firestore Native Standard, `freeTier=true`, PITR disabled).

## Manual Deployment (Only After Explicit Owner Approval)
1. Render the ignored local file without printing the UID:
   ```bash
   python3 scripts/prepare_firestore_rules.py
   ```
2. Review `security/firestore.rules.local` locally (do **not** commit it; `.gitignore` excludes it).
3. Verify project & billing status (`thawabiti-personal`, `billingEnabled=false`).
4. Deploy **only** Firestore rules using Firebase CLI after explicit owner authorization.
