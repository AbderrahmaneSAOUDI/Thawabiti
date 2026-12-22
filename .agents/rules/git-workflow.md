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

The owner extended the version rule on 2026-12-22 to the entire GitHub
history starting with the first commit containing `app/pubspec.yaml`.
Keep the five earlier commits unchanged. Use this subject format.

`vMAJOR.MINOR.PATCH: short description`

Read the top-level `version:` in that commit's `app/pubspec.yaml`. Prefix
the part before `+` with `v`. Keep `+BUILD` in the manifest
for Android distribution and exclude it from the Git prefix. For example,
`version: 1.27.47+1` gives `v1.27.47: correct unified commit versioning`.

The application manifest is the single source of truth. There is no
independent commit counter. Complete the request with the version helper
before choosing the final commit subject. Do not increment the version
again just to name a commit or retry the same request. If more than one
commit is necessary within a request, derive each prefix from the manifest
in its own tree. Commits with the same version share the same prefix.
Document revisions remain independent.

Run the [read-only check](../../scripts/check_commit_version.py) from the
repository root. On Windows replace `python3` with `py -3`.

1. Stage the intended manifest and run
   `python3 scripts/check_commit_version.py --staged "MESSAGE"` with the
   proposed subject. Verify that the commit will use that staged manifest.
2. Run `python3 scripts/check_commit_version.py HEAD` after committing.
   Resolve any mismatch before pushing.
3. After pushing, confirm the GitHub branch tip equals the local SHA and
   run `python3 scripts/check_commit_version.py SHA` for that published commit.

Agents using the GitHub API must perform equivalent checks. To audit a full
branch, run `python3 scripts/check_commit_version.py --history REVISION`
in a complete checkout. A failed check does not authorize a history rewrite.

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

For an authorized version correction, change only mismatched subject
prefixes. Preserve descriptions, message bodies, authors, committers,
timestamps, commit order and every file tree. Keep a local backup and
compare the original and rewritten histories before publishing. Audit
the full branch before and after pushing.

If the branch has no GitHub upstream or an unexpected history conflict
prevents a safe rewrite, stop and report the situation instead of guessing.
Report the commit and push results, along with any incomplete verification.
