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

Under AIM-02, publish stable, tested scoped checkpoints during an authorized
request. Intermediate commits retain the current manifest version; use the
same request ID and complete the version helper once when the request is
complete. Check each commit and push individually. A checkpoint is not owner
acceptance or completion of a stage.

## Commit message format

COMMIT-NUMBERING-01 starts after the fixed transition commit `62afcf69860f16a20ef2dc17d920552f2405a424` at `C0075`. New subjects use `C<SEQUENCE> | vMAJOR.MINOR.PATCH: short description`. Use `python3 scripts/check_commit_version.py --next` to derive the next number from complete linear history. A non-linear or incomplete history requires owner resolution; numbers are not globally reserved across parallel branches. The app version comes from the manifest in the commit, without `+BUILD`; repeated app versions are valid. The five pre-manifest and 69 legacy versioned commits retain their historical subjects. This decision does not authorize rewriting history.

Stage the manifest and verify `python3 scripts/check_commit_version.py --staged "MESSAGE"`; after commit run `python3 scripts/check_commit_version.py HEAD` and `python3 scripts/check_commit_version.py --history HEAD`. After push compare local and remote SHA and validate the published commit and complete history. Use the scoped procedure and never force push for COMMIT-NUMBERING-01.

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
