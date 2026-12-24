---
trigger: model_decision
description: Apply when drafting, reviewing or changing official specifications or resolving conflicting requirements.
---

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
