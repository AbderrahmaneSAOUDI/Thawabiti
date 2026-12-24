# Thawabiti — Agent Instructions

## 1. Project Identity

- Project name: Thawabiti
- Arabic name: ثوابتي
- Project type: Personal productivity and self-development application.
- Target user: A single personal user.
- Target platform: Android only. Web is available for development and synthetic-data preview only; Android is the production acceptance target.

## 2. Technical Constraints

- Use Flutter and Dart.
- Follow a local-first architecture.
- Essential local functions must work offline after initial device setup. Authentication of a new device, cloud synchronization, permanent distributed constant deletion and shared historical restoration require connectivity per the specification.
- Use a local database for persistent storage.
- Offline-first + Cloud Sync is owner-approved: Firebase Spark only, Firestore Standard and Google Sign-In. See [approved scope and no-billing policy](docs/10_SYNC_AND_BACKUP.md). The [approved specification 4.0.0](docs/03_DAILY_CONSTANTS.md) and [unified detailed design](docs/17_DAILY_CONSTANTS_DETAILED_DESIGN.md) establish the baseline; each implementation stage requires explicit owner authorization, individually or as a named stage in an authorized batch (AIM-01). Historical specifications must not reactivate superseded requirements.
- Use Markdown for project documentation and reports.
- Do not introduce unnecessary technologies or dependencies.

## 3. Development Environment

- Primary IDE: Antigravity.
- Supported development operating systems: Windows 11 and Fedora Linux.
- Do not require Android Studio.
- Do not require macOS or iOS development tools.
- Use a physical Android phone for application testing.
- Prefer command-line development tools.
- Automate development tasks whenever practical.

## 4. Financial Constraints

- The project must remain completely free to develop and operate within its intended personal usage.
- Use free and open-source tools whenever possible.
- Do not introduce paid subscriptions, paid APIs, or paid AI design tools.
- Do not activate billing accounts.
- Zero-Cost & No-Billing Policy: never add a payment card, link Cloud Billing, activate Blaze or paid trials, or use billing-required services. Stop and report any payment requirement; preserve local operation and pending changes when free quotas are exhausted. See [policy](docs/10_SYNC_AND_BACKUP.md).

## 5. Core Project Concepts

The application will revolve around:

- [Daily constants](docs/03_DAILY_CONSTANTS.md).
- Personal habits.
- SMART goals.
- Capsule system.
- Progress tracking.
- Personal reflection.
- Daily, weekly, and monthly reports.

The detailed definitions and business rules must be documented and approved before implementation.
Follow the approved [Balanced MVP scope](docs/03_DAILY_CONSTANTS.md#1-الغرض-والنطاق) and
[feature prompt](prompts/DAILY_CONSTANTS.md) for Daily Constants. Follow the scope of the owner’s
request for any technical design or implementation.

## 6. Documentation Rules

- Documentation must precede implementation.
- Treat approved documents in `docs/` as the primary source of truth.
- Preserve the existing numbered file naming convention.
- Do not invent or silently modify project requirements.
- Record important architectural decisions.
- Clearly distinguish approved decisions from proposals.
- Keep documentation consistent with actual implementation.

### Official Documentation Lifecycle

All official project specification documents must use one of the following statuses:

| Status | Meaning |
|---|---|
| DRAFT | The document is being written or revised. It is not an approved implementation authority. |
| IN REVIEW | The document is ready for owner review and discussion. |
| APPROVED | The project owner has explicitly approved this revision. |
| SUPERSEDED | The revision has been replaced by a newer approved revision or document. |

The normal documentation lifecycle is:

`DRAFT → IN REVIEW → APPROVED → SUPERSEDED`

Direct approval is allowed when the owner has explicitly authorized the required document changes and final approval.

#### Document Metadata

Official specification documents must include:

- Document title.
- Document revision.
- Document status.
- Approval date, when applicable.
- Approval authority, when applicable.
- A reference to the explicit approval decision or an appropriate local approval record.

Documents that are not yet approved must not contain fabricated approval dates or approval claims.

This requirement applies to official specifications as they are populated or revised. It does not require adding metadata to every Markdown file, task list, prompt, rule, or skill.

#### Document Revisioning

Document revisions are independent of the Flutter application version.

Use a simple three-part revision format:

`MAJOR.MINOR.PATCH`

- MAJOR: A substantial approved change to scope, foundational principles, or business rules.
- MINOR: A backward-compatible addition, clarification, or extension.
- PATCH: Editorial corrections that do not change the meaning or approved requirements.

Initial formal approval may establish revision `1.0.0`.

Document revision numbers do not follow the application prompt-versioning clock.

#### Approval Authority

- The project owner is the final authority for project specification approval.
- AI agents cannot approve their own proposals.
- Approval must be based on explicit owner authorization.
- Completing a document draft does not constitute approval.
- Completing a verification task does not constitute approval.
- A Git commit does not automatically constitute approval.
- Approval of a high-level document does not automatically approve unresolved detailed requirements.

#### Modification of Approved Documents

- Approved specifications remain the source of truth until a replacement revision is approved.
- Changes affecting approved business rules, project scope, or foundational decisions require explicit owner authorization.
- Editorial corrections may be made without changing approved meaning and must be traceable.
- Proposed substantive changes must remain identified as proposals until approved.
- Do not silently replace the approved baseline with an unapproved draft.
- Use Git history and existing project records to preserve previous revisions.
- Record significant approved changes in `CHANGELOG.md`.

#### Conflict Resolution

When approved documents conflict:

1. Identify the conflicting requirements.
2. Verify the relevant approval records.
3. Determine whether an approved resolution already exists.
4. If no approved resolution exists, report the conflict to the project owner.
5. Do not silently choose or invent a replacement business rule.

Project constraints remain mandatory unless explicitly revised by the owner.

#### Documentation Governance Scope

Do not introduce unnecessary approval infrastructure.

Use the existing Markdown files, Git history, TODO lists, and changelog.

Do not create a separate documentation database, approval service, agent skill, or paid workflow for this purpose.

## 7. Task Management

- Use the `TODO/` directory to manage development tasks.
- Break large tasks into small, measurable, and verifiable tasks.
- Use Markdown checkboxes.
- Track completed tasks in `TODO/99_COMPLETED.md`.
- Update relevant task files after implementation and verification.
- Never mark an unverified task as completed.

## 8. AI Agent Behavior

- Read AGENTS.md before starting any task.
- Read relevant documentation and TODO files.
- Inspect existing files before modifying them.
- Do not overwrite unrelated work.
- Do not make major architectural decisions without user approval.
- Ask for clarification when essential requirements are missing.
- Prefer simple, maintainable solutions for a single personal user (PUSR); avoid speculative design and keep deferred ideas in TODO.
- Avoid overengineering.
- Do not claim successful execution or testing without evidence.
- Report blockers, errors, assumptions, and incomplete work.

Start with a path listing and a targeted search. Use the [code map](docs/09_ARCHITECTURE.md)
and [test map](docs/11_TESTING.md) to find relevant files. Load only the matching
[rule](.agents/rules/) or [task skill](.agents/skills/). Skip generated output, caches,
full archives, and unrelated documents during routine work.

## 9. Code Quality

- Follow Dart and Flutter conventions.
- Use clear and descriptive English identifiers.
- Separate business logic from presentation.
- Avoid unnecessary abstractions and duplicated code.
- Prioritize reliability, maintainability, privacy, and offline functionality.
- Never hardcode credentials or secrets.

## 10. Design Principles

- Prioritize simplicity and ease of use.
- Support exactly Arabic (RTL, default) and English (LTR), with immediate switching and locally persisted preference.
- Follow the approved [Liquid Glass-inspired UI and localization requirements](docs/07_UI_DESIGN.md).
- Minimize unnecessary user interactions.
- Avoid distracting interface elements.
- Do not require manual design work from the user.
- Do not depend on paid design tools.
- Final design decisions must follow approved project documentation.

## 11. Git and Version Control

- Preserve the existing Git repository.
- Never delete existing Git history.
- Never perform destructive Git operations without approval.
- After each user prompt, every agent must follow the [Git workflow rule](.agents/rules/git-workflow.md), unless the user instructs otherwise.
- Use `vMAJOR.MINOR.PATCH: short description` without a separate commit counter. Increment the manifest PATCH once for every commit, including checkpoints. The subject must match that commit’s manifest without `+BUILD`. The rule applies after `62afcf69860f16a20ef2dc17d920552f2405a424`; earlier history is preserved.
- Follow the [version checks](.agents/rules/git-workflow.md#commit-message-format) before committing, after committing and after pushing. Rewriting published history requires an explicit owner request.
- Maintain CHANGELOG.md for significant project changes.

## 12. Communication

- Communicate with the project owner in Arabic.
- Use English for source code identifiers and technical file names.
- Explain important decisions clearly.
- Report what was changed, verified, and left incomplete.

## 13. AIM-01 — Accelerated Implementation Mode

The owner approved AIM-01 on 2026-12-23. Named stages may be authorized in one batch; preserve their dependencies and run the required verification before advancing. Correct in-scope failures autonomously, retain essential evidence, and update existing documentation without duplicate reports. Group device checks where no mandatory dependency is deferred. Distinguish implemented, verified, pending owner acceptance, owner accepted, and blocked. Increment the manifest version for each commit. Stop only affected work for unresolved requirements, data risk, billing, unsafe Git, failed mandatory gates, or required owner intervention.

AIM-01-A and M3 are owner accepted. AIM-01-B authorizes IMP-08A–08C subject to technical gates. AIM-03 authorizes early IMP-09 local UI after IMP-08A, with independent local UI and synthetic testing allowed while real authentication awaits the owner or phone. Finish IMP-08B–08C and IMP-09 cloud integration afterward. IMP-10 requires separate authorization.

## 14. AIM-02 — Incremental checkpoints

The owner approved AIM-02 on 2026-12-23. Commit and push each stable, tested, logically scoped unit without waiting for the batch to finish. Checkpoints do not imply owner acceptance. Derive each subject from its manifest and increment PATCH for every commit, including intermediate commits; use a distinct stable version-helper ID for each commit and reuse it only for retries. Preserve unrelated work and publish no unstable code, secrets or personal data. Resume from the last published checkpoint.
