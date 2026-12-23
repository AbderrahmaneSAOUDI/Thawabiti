---
name: scoped-commit
description: Load when committing a defined task, including the per-prompt Git workflow.
---

# Commit a scoped change

Inspect `git status --short`, `git diff`, and `git diff --cached` first.
Identify task-owned paths and check untracked files before adding them.
If a path mixes unrelated edits, isolate the intended hunks in a temporary
index or ask the owner to resolve unclear ownership.

Before every commit, including checkpoints, run the [version helper](../../rules/versioning.md) with a distinct stable ID for that commit, reused only for retries. Stage the manifest and task-owned paths explicitly. Derive `MESSAGE` as `vMAJOR.MINOR.PATCH: description` from the staged manifest, excluding `+BUILD`, and check it with `python3 scripts/check_commit_version.py --staged "MESSAGE"`. Review the staged diff.

Use `git commit --only -m "MESSAGE" -- PATHS` so unrelated staged files stay
staged. This form commits the working-tree contents of the named files,
so recheck them for unstaged edits first. Inspect the resulting commit and
remaining staged diff. Run `python3 scripts/check_commit_version.py HEAD`
and resolve any mismatch before pushing.
Follow the [Git workflow rule](../../rules/git-workflow.md#commit-message-format)
to verify the upstream SHA and repeat the comparison on the published commit.
