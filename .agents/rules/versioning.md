---
trigger: model_decision
description: Load when calculating a Thawabiti version, finishing a request, or configuring the Stop hook.
---

# Prompt versioning

`app/pubspec.yaml` owns the version. Keep one top-level line in the form
`version: MAJOR.MINOR.PATCH+BUILD`. Preserve MAJOR. MINOR is the difference in
calendar dates between today in Europe/Berlin and the first commit on 2026-11-25.
Add exactly one to PATCH at the end of each completed Thawabiti user request,
carrying it across days. For example, the next day's first completion takes
`1.0.2+1` to `1.1.3+1`. Manage Android BUILD separately for distribution.

App Version, Android BUILD and document revision remain independent. COMMIT-NUMBERING-01 adds a Git-derived commit sequence after transition `62afcf69860f16a20ef2dc17d920552f2405a424`. New subjects are `C<SEQUENCE> | vMAJOR.MINOR.PATCH: short description`, with at least four digits; get the sequence from `python3 scripts/check_commit_version.py --next`. The manifest supplies the app version, excluding `+BUILD` in the subject. Repeated app versions are valid. Preserve the previous unnumbered subjects and pre-manifest history. Never maintain a separate counter file. See the [Git workflow](git-workflow.md#commit-message-format).

AIM-02 intermediate checkpoints retain the current manifest version. They do
not complete the request or trigger an additional PATCH increment; the final
completion uses the same stable request ID across retries.

From the repository root, use the [version helper](../../scripts/prompt_version.py)
with Python 3.9+ and Europe/Berlin timezone data (system zoneinfo or Python
`tzdata` on Windows). Use `python3` on Fedora or `py -3` on Windows.

```text
python3 scripts/prompt_version.py preview REQUEST_ID
python3 scripts/prompt_version.py complete REQUEST_ID
```

Preview prints the candidate without reserving it. For a release, pass
`--expect VERSION` to `complete` to reject a stale preview. Release and Stop
must share the same opaque, workspace-unique submission ID across retries.
The ignored `.agents/state/` directory holds local completion receipts. Retain
it across restarts and delayed events. The helper only stores hashed IDs and
version receipts. A missing manifest leaves the workspace untouched.

## Activate in Antigravity

Leave Stop inactive until the manifest exists and the host exposes a proven
completion signal and stable submission ID. In a disposable workspace, observe
a successful final stop, an interrupted run, a repeat of one stop, and two
separate submissions of identical text. Verify that retries retain their ID
and both submissions have distinct IDs. Conversation ID, attempt number,
prompt text, and event timestamps alone cannot establish this contract.

Then register one workspace Stop handler in `.agents/hooks.json`. Its adapter
must read the host JSON on stdin, check the workspace and successful, fully
idle completion, and pass the verified ID to `complete` as an argument.
Skip interim, failed, cancelled, or unidentified events. Translate success
into the host's normal stop response and surface helper failures for retry.
Keep Git operations, publishing, and background processes outside this hook.
See the [Antigravity IDE hook contract](https://antigravity.google/docs/ide/hooks).
