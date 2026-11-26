---
name: scoped-commit
description: Load when committing a defined task, including the per-prompt Git workflow.
---

# Commit a scoped change

Inspect `git status --short`, `git diff`, and `git diff --cached` first.
Identify task-owned paths and check untracked files before adding them.
If a path mixes unrelated edits, isolate the intended hunks in a temporary
index or ask the owner to resolve unclear ownership.

For wholly task-owned files, stage only the explicit paths with
`git add -- PATHS`. Review their staged diff, then use
`git commit --only -m "MESSAGE" -- PATHS` so unrelated staged files stay
staged. This form commits the working-tree contents of the named files,
so recheck them for unstaged edits first. Inspect the resulting commit and
remaining staged diff. Follow the [Git workflow rule](../../rules/git-workflow.md)
for pushing the completed task.
