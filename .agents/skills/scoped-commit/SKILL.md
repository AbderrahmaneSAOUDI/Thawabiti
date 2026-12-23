---
name: scoped-commit
description: Load when committing a defined task, including the per-prompt Git workflow.
---

# Commit a scoped change

Inspect `git status --short`, `git diff`, and `git diff --cached` first.
Identify task-owned paths and check untracked files before adding them.
If a path mixes unrelated edits, isolate the intended hunks in a temporary
index or ask the owner to resolve unclear ownership.

For AIM-02 checkpoints retain the current manifest version. Complete the
[version helper](../../rules/versioning.md) once at request completion,
reusing the same request ID for retries. For wholly task-owned files, stage
only the explicit paths with `git add -- PATHS`, including `app/pubspec.yaml`
when it changes.
Review their staged diff. Obtain the sequence with `python3 scripts/check_commit_version.py --next`. Derive `MESSAGE` as `C<SEQUENCE> | vMAJOR.MINOR.PATCH: description` from the actual manifest that will be committed, excluding `+BUILD`. Check the proposed subject
with `python3 scripts/check_commit_version.py --staged "MESSAGE"` (use
`py -3` on Windows).

Use `git commit --only -m "MESSAGE" -- PATHS` so unrelated staged files stay
staged. This form commits the working-tree contents of the named files,
so recheck them for unstaged edits first. Inspect the resulting commit and
remaining staged diff. Run `python3 scripts/check_commit_version.py HEAD`
and resolve any mismatch before pushing.
Follow the [Git workflow rule](../../rules/git-workflow.md#commit-message-format)
to verify the upstream SHA and repeat the comparison on the published commit.
