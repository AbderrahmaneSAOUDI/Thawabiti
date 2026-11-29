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

Use one consistent format for new commits:

`vMAJOR.MINOR.PATCH: short description`

The commit sequence version is independent of the Flutter application version
and document revisions. Increase PATCH for each successive commit on the
project's main history, carrying to MINOR and MAJOR when needed. Keep the
description concise and specific. The initial repository commit uses
`v1.0.0: initial project files`.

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
