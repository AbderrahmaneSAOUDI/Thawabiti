# Thawabiti — Project Backlog

## Phase 00 — Project Foundation

- [x] Verify the initial repository structure.
- [x] Verify root AGENTS.md.
- [x] Verify project-specific agent rules.
- [x] Verify task-specific agent skills.
- [x] Inspect the prompt versioning helper and confirm its recorded results for nine isolated Windows tests. Those tests were not rerun for Task 03.1.
- [x] Verify the official project overview, revision 1.0.0.
- [x] Verify the official project vision, revision 1.0.0.
- [x] Obtain owner approval for the foundation documents.
- [x] Establish the official documentation lifecycle and approval rules.

## Phase 01 — Core System Specifications

- [x] Record the historical Daily Constants draft revision 0.1.0 in the [completed work log](99_COMPLETED.md).
- [ ] Recover the original Daily Constants methodological reference if it becomes available. The owner's TASK 04.2 decision supplies the approved product requirements.
- [x] [TASK 04.2](03_CORE_FEATURES.md#task-042) — Finalize the approved Daily Constants specification and Balanced MVP.
- [ ] Review the SMART goals reference materials.
- [ ] Populate `prompts/SMART_GOALS.md`.
- [ ] Define the SMART goals system.
- [ ] Complete `docs/04_SMART_GOALS.md`.
- [ ] Review the capsule system reference materials.
- [ ] Populate `prompts/CAPSULE_SYSTEM.md`.
- [ ] Define the capsule system.
- [ ] Complete `docs/05_CAPSULE_SYSTEM.md`.
- [ ] Define the relationships between the three core systems.
- [ ] Obtain owner approval for the core system specifications.

## Phase 02 — Product Requirements

- [ ] Identify functional requirements.
- [ ] Identify non-functional requirements.
- [ ] Define business rules.
- [ ] Define acceptance criteria.
- [x] Record the approved [Daily Constants Balanced MVP scope](../docs/03_DAILY_CONSTANTS.md#1-الغرض-والنطاق).
- [ ] Document [Balanced MVP requirements](../docs/03_DAILY_CONSTANTS.md#1-الغرض-والنطاق) in [the general requirements](../docs/02_REQUIREMENTS.md) during technical planning. Keep requirements for other systems pending until their specifications are approved.

## Phase 03 — User Experience and Design

- [ ] Define user journeys.
- [ ] Define application screens.
- [ ] Define navigation.
- [x] Record approved Arabic RTL / English LTR and Liquid Glass requirements in [UI design addendum](../docs/07_UI_DESIGN.md).
- [ ] Complete `docs/06_USER_EXPERIENCE.md`.
- [ ] Establish the design system.
- [ ] Generate wireframes and mockups using free tools.
- [ ] Complete `docs/07_UI_DESIGN.md`.

## Phase 04 — Technical Planning

- [x] The approved Daily Constants storage uses Drift and SQLite on Android.
- [ ] Define the data model.
- [ ] Define data migrations.
- [x] Record the Daily Constants nine-table design reference in `docs/08_DATABASE.md`. See [local implementation and remaining checks](02_DATABASE.md).
- [ ] Evaluate state management options.
- [ ] Define application architecture.
- [ ] Extend the existing code map without removing it.
- [ ] Complete `docs/09_ARCHITECTURE.md`.
- [ ] Define backup and restoration.
- [x] Record owner-approved Offline-First + Cloud Sync and [Zero-Cost & No-Billing Policy](../docs/10_SYNC_AND_BACKUP.md).
- [ ] Complete `docs/10_SYNC_AND_BACKUP.md`.
- [ ] Extend the existing test map.
- [ ] Complete `docs/11_TESTING.md`.
- [x] Record the [Daily Constants development roadmap](../docs/12_ROADMAP.md).
- [x] Adopt Daily Constants specification 3.0.0 after TSR/PUSR; see [technical planning](03_CORE_FEATURES.md#01-التصميم-التقني).
- [x] IMP-00 consolidated [4.0.0](../docs/03_DAILY_CONSTANTS.md), [SDD-01–05](../docs/17_DAILY_CONSTANTS_DETAILED_DESIGN.md), AC01–28 and the 14-stage plan under the owner's reconstruction authorization. CSDR/CSDD historical source gaps recorded. That authorization covered documentation only.

## Phase 05 — Development Environment

- [x] Verify Flutter SDK requirements.
- [x] Verify Android command-line tools.
- [x] Verify physical Android device connectivity via ADB.
- [x] Verify Flutter analysis and the Android debug APK build on Windows 11.
- [x] Verify development on Fedora Linux.
- [x] Initialize the Flutter project inside `app/` for Android (with Web also technically configured during initialization; product scope remains Android-only).
- [x] Establish the initial application version.
- [ ] Verify the Antigravity completion event and submission ID contract.
- [ ] Activate the Stop handler only when all documented prerequisites are satisfied.
- [x] [IMP-01](01_SETUP.md#imp-01) — COMPLETED on 2026-12-22. The owner confirmed 7/7 on the corrected 1.27.44+1 Debug APK, including the Android launcher name.

## Phase 06 — Core Development

- [x] [IMP-02 — COMPLETED](99_COMPLETED.md#imp-02-closure). Domain and logical time implemented. Owner confirmed 4/4 Android shell checks on 1.27.49+1.
- [x] IMP-03 — COMPLETED. M1 — COMPLETED. Owner accepted 6/7 on Android under [IMP03-D01](99_COMPLETED.md#imp03-d01). The [mandatory offline check](06_TESTING.md#imp-10) remains pending for IMP-10.
- [x] [IMP-08A](01_SETUP.md#imp-08a) — COMPLETED — OWNER ACCEPTED ([M4-M5-closure](99_COMPLETED.md#m4-m5-closure)). Spark / no billing confirmed, `(default)` Firestore Standard verified, `com.saoudi.thawabiti` registered and bound, TRSP v1 rules deployed, live Google Sign-In verified.
- [x] Implement local persistence in IMP-03.
- [x] [IMP-04 local management](../docs/09_ARCHITECTURE.md#imp-04) implemented and tested.
- [x] [Owner accepted IMP-04 and IMP04-R01](99_COMPLETED.md#imp04-closure). M1–M6 (`IMP-00`–`IMP-10`, incl. `IMP-08A/B/C` and `AIM-03` not counted separately) are owner accepted: **14/14 phases (100%)**. `IMP03-D01` is closed, verified, and owner accepted. See [M4-M5-closure](99_COMPLETED.md#m4-m5-closure) and [M6-MVP-closure](99_COMPLETED.md#m6-mvp-closure).
- [x] Implement and formally accept the Daily Constants MVP (`14/14`, [M6-MVP-closure](99_COMPLETED.md#m6-mvp-closure)).
- [ ] Implement SMART goals.
- [ ] Implement the capsule system.
- [ ] Implement progress tracking.
- [ ] Implement approved application screens.
- [ ] Implement personal reflection.
- [ ] Implement daily reports.
- [ ] Implement weekly reports.
- [ ] Implement monthly reports.
- [ ] Implement Markdown export.
- [ ] Implement approved backup and restoration features.

## Phase 07 — Testing and Release

- [ ] Run static analysis.
- [ ] Run unit tests.
- [ ] Run widget tests.
- [ ] Verify offline functionality.
- [ ] Verify Arabic RTL and English LTR, localization, Liquid Glass levels and appearance persistence.
- [ ] Verify data persistence.
- [ ] Test on a physical Android phone.
- [ ] Verify the [Balanced MVP acceptance conditions](../docs/03_DAILY_CONSTANTS.md#شروط-قبول-mvp).
- [ ] Prepare the first Android APK.
- [ ] Document known limitations.

## Phase 08 — Continuous Improvement

- [ ] Review actual personal usage.
- [ ] Identify usability problems.
- [ ] Collect improvement ideas.
- [ ] Prioritize improvements.
- [ ] Review project documentation regularly.
