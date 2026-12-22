---
name: scoped-commit
description: Load when committing a defined task, including the per-prompt Git workflow.
---

# Commit a scoped change

Inspect `git status --short`, `git diff`, and `git diff --cached` first.
Identify task-owned paths and check untracked files before adding them.
If a path mixes unrelated edits, isolate the intended hunks in a temporary
index or ask the owner to resolve unclear ownership.

Complete the [version helper](../../rules/versioning.md) once per request,
reusing the same request ID for retries. For wholly task-owned files, stage
only the explicit paths with `git add -- PATHS`, including `app/pubspec.yaml`.
Review their staged diff. Derive `MESSAGE` from the actual manifest that will
be committed, excluding `+BUILD` from the prefix. Verify that the subject
matches `vMAJOR.MINOR.PATCH: short description` before committing.

Use `git commit --only -m "MESSAGE" -- PATHS` so unrelated staged files stay
staged. This form commits the working-tree contents of the named files,
so recheck them for unstaged edits first. Inspect the resulting commit and
remaining staged diff. Compare the committed prefix with MAJOR.MINOR.PATCH
from `git show HEAD:app/pubspec.yaml`. Resolve any mismatch before pushing.
Follow the [Git workflow rule](../../rules/git-workflow.md#commit-message-format)
to verify the upstream SHA and repeat the comparison on the published commit.
