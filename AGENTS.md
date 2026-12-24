# Thawabiti — ثوابتي

Read this before work. A current copy already supplied in context counts.
Reply in Arabic. Use English identifiers and technical filenames. Report changes,
executed checks, assumptions, blockers and pending work concisely.

## Work efficiently

- Start with a path listing and targeted search. Reuse a fresh session snapshot.
  For cross-file tasks run `python3 scripts/lookup.py TERM` once for matching
  map and TODO lines. Follow the source links and read surrounding requirements.
  Use matching rows of [code](docs/09_ARCHITECTURE.md) and [test](docs/11_TESTING.md)
  maps, relevant TODOs and approved sections. Inspect files before editing.
- Search headings or symbols first. Read small ranges, expand for dependencies
  and ambiguity. Skip caches, generated output, archives and full completion
  logs by default. Reuse evidence until inputs change. Batch independent reads.
- Load matching [.agents/rules](.agents/rules/) and [skills](.agents/skills/)
  on demand. For noisy checks use [efficient-checks](.agents/skills/efficient-checks/SKILL.md).
  Keep required gates, inspect failures and verify actual exit codes.
- Preserve unrelated work. Maintain measurable Markdown checkboxes in TODO/
  and record only verified outcomes in TODO/99_COMPLETED.md. Keep docs current
  and record significant changes in CHANGELOG.md.

## Scope and approvals

Personal productivity for one user (PUSR). Use simple maintainable Flutter/Dart,
local database, separate domain and UI. No unnecessary dependencies or secrets.
Android only for production acceptance on a physical phone. Web for development
and synthetic preview only. Prefer automated CLI on Fedora and Windows 11 with
Antigravity. Do not require Android Studio, macOS or iOS tools.
Keep Wi-Fi and hotspot connected, never enable airplane mode. Obtain explicit
permission before stopping the personal app. Preserve personal data.

Document before implementation. Use approved docs as authority. Follow
[documentation rules](.agents/rules/documentation.md) for specifications,
approvals and conflicts. Only the owner approves scope, business rules,
major architecture and implementation stages. Ask about unresolved requirements.
Preserve the Balanced MVP [4.0.0](docs/03_DAILY_CONSTANTS.md),
[feature prompt](prompts/DAILY_CONSTANTS.md) and [design](docs/17_DAILY_CONSTANTS_DETAILED_DESIGN.md).
Ignore superseded requirements. Follow [Liquid Glass UI](docs/07_UI_DESIGN.md),
minimal interactions, no manual design work, exactly Arabic RTL default and
English LTR with immediate locally persisted switching.

Local-first after setup. New-device authentication, sync, permanent distributed
deletion and shared historical restoration require connectivity.
[Free only](docs/10_SYNC_AND_BACKUP.md), prefer open source. Firebase Spark,
Firestore Standard and Google Sign-In. No cards, billing, Blaze, paid trials,
paid subscriptions, APIs, design tools or billing-required services. Stop and
report payment requirements. Preserve local operation and pending changes at quota.

## Delivery

For every prompt follow [Git workflow](.agents/rules/git-workflow.md) unless
the owner directs otherwise. Preserve history. No destructive Git operations
or rewrites without explicit authorization. Commit and push each stable tested
scoped unit. Advance manifest PATCH once per commit with a unique helper ID
reused only for retries. Use `vMAJOR.MINOR.PATCH: description` without BUILD
or counter after `62afcf69860f16a20ef2dc17d920552f2405a424`. Verify staged,
committed and published versions, history and upstream SHA.

## 13. AIM-01 — Accelerated Implementation Mode

The owner approved AIM-01 on 2026-12-23. Named stages may be authorized in one batch; preserve their dependencies and run the required verification before advancing. Correct in-scope failures autonomously, retain essential evidence, and update existing documentation without duplicate reports. Group device checks where no mandatory dependency is deferred. Distinguish implemented, verified, pending owner acceptance, owner accepted, and blocked. Increment the manifest version for each commit. Stop only affected work for unresolved requirements, data risk, billing, unsafe Git, failed mandatory gates, or required owner intervention.

AIM-01-A and M3 are owner accepted. AIM-01-B authorizes IMP-08A–08C subject to technical gates. AIM-03 authorizes early IMP-09 local UI after IMP-08A, with independent local UI and synthetic testing allowed while real authentication awaits the owner or phone. Finish IMP-08B–08C and IMP-09 cloud integration afterward. IMP-10 requires separate authorization.

## 14. AIM-02 — Incremental checkpoints

The owner approved AIM-02 on 2026-12-23. Commit and push each stable, tested, logically scoped unit without waiting for the batch to finish. Checkpoints do not imply owner acceptance. Derive each subject from its manifest and increment PATCH for every commit, including intermediate commits; use a distinct stable version-helper ID for each commit and reuse it only for retries. Preserve unrelated work and publish no unstable code, secrets or personal data. Resume from the last published checkpoint.
