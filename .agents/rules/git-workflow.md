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

The owner's correction of 2026-12-22 applies to the commit introducing it
and every subsequent commit. Use the following subject format.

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
in its own tree. Document revisions remain independent.

1. Before committing, verify the proposed prefix against MAJOR.MINOR.PATCH
   in the manifest that will actually be committed.
2. After committing, repeat the comparison using `git log -1 --format=%s`
   and `git show HEAD:app/pubspec.yaml`. Resolve any mismatch before pushing.
3. After pushing, confirm the upstream SHA and repeat the comparison using
   the subject and manifest from that exact published commit.

Agents using the GitHub API must perform equivalent checks. Preserve all
historical commit subjects, including the initial commit.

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
