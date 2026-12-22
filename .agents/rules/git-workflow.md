---
trigger: always_on
description: Commit and push changes from each completed agent prompt.
---

# Git workflow

For each user prompt, every agent must commit the changes made for that
prompt and push the commit to the current branch's GitHub upstream after the
work and appropriate verification are complete. The user's instructions for a
particular prompt take precedence, including a request not to commit or push.

Use the [scoped commit procedure](../skills/scoped-commit/SKILL.md). Preserve
unrelated staged and unstaged changes, and do not include them in the commit.
Before the final commit, advance `app/pubspec.yaml` using the
[versioning rule](versioning.md) and `scripts/prompt_version.py`, with one
stable request ID retained across retries. Include the manifest in the scoped
commit. Follow the existing MAJOR, MINOR, PATCH, and BUILD semantics; do not
invent IDs for earlier prompts or activate Stop before its prerequisites.
Do not create an empty commit when the prompt produces no repository changes.

## Commit message format

Use one consistent format for all new commits from the owner-approved
transition on 2026-12-22:

`vMAJOR.MINOR.PATCH+BUILD: short description`

The complete version after the leading `v` must exactly equal the top-level
`version:` value in `app/pubspec.yaml` contained in that commit, including
`+BUILD`. For example, `version: 1.27.46+1` requires a commit subject
beginning with `v1.27.46+1: `. Keep the description concise and specific.

The application manifest is the single source of truth; the independent
commit counter is abolished. Complete the request with the version helper
before choosing the final commit subject. Do not increment the version
again just to name a commit or retry the same request. If more than one
commit is necessary within a request, each uses the actual manifest version
in its own tree. Document revisions remain independent.

Before committing, compare the proposed prefix with the manifest contents
that will actually be committed. After committing, inspect the subject and
the manifest in that exact commit (for example, `git log -1 --format=%s`
and `git show HEAD:app/pubspec.yaml`). Do not push a mismatch; correct it
safely before publishing. After pushing, verify the upstream commit SHA,
subject and manifest version. Agents operating through the GitHub API
must perform the equivalent checks on the candidate and published tree.

This rule is prospective and applies to the commit introducing it. Legacy
commit subjects (including the initial commit) are historical records;
do not rewrite them to enforce this rule.

## Renaming existing commits

Do not rewrite published commit history by default. When the project owner
explicitly asks to rename or reorganize existing commits, that request
authorizes the required history rewrite and any force push needed to update
the same GitHub branch. First fetch and inspect all local and upstream
histories, confirm the target branch and complete commit range, and preserve
all existing changes and commit authorship. Use `--force-with-lease`, never
plain `--force`, and stop if the upstream changed since inspection or the
rewrite would discard commits that are outside the requested scope. Report
the old and new branch tips and the rewritten range.

If the branch has no GitHub upstream or an unexpected history conflict
prevents a safe rewrite, stop and report the situation instead of guessing.
Report the commit and push results, along with any incomplete verification.
