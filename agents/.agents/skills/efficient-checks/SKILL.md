---
name: efficient-checks
description: Bound noisy commands, find project documentation or inspect local usage.
---

From the project root use python3 (Windows py -3). Search docs with
`python3 .agents/bin/lookup.py TERM`. Follow hits to source. For noninteractive
checks without secrets use `python3 .agents/bin/brief.py COMMAND ARGS...`.
Check exit status and skips. On clipped failures inspect the private log in
small ranges and remove it after use. Run gates separately. For usage questions
only, run `python3 .agents/bin/codex_usage.py` or
`python3 .agents/bin/gemini_usage.py`. Keep results local and distinguish
cached inputs, generated tokens, tool text and elapsed time.
