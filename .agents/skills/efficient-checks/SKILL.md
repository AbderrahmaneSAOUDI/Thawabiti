---
name: efficient-checks
description: Bound noisy checks, locate project evidence or diagnose Codex or Gemini CLI token use.
---

For project evidence, search a distinctive symbol or stage ID with
`python3 scripts/lookup.py TERM`. Results are excerpts, up to three per file.
Check actual code and approved sections before deciding scope.

For performance inquiries only, use `python3 scripts/gemini_usage.py` for Gemini CLI
(session totals, no first-token timing) or `python3 scripts/codex_usage.py` for Codex.
Compare similar completed turns across recent session files. Separate first
token latency from elapsed time, uncached from cached inputs and tool text
characters from tokens. No estimates of cost or savings from unrelated tasks.

For noninteractive checks without secrets, run `python3 scripts/brief.py COMMAND ARGS...` from root or
`python3 ../scripts/brief.py flutter test --no-pub` from app/ (Windows uses
`py -3`). Use --no-pub only with current dependencies. Run gates separately.
The helper merges stdout and stderr, returns the command status and shows
the tail. For clipped failures inspect the private temporary log with a
targeted search and short ranges, then remove that log. Never publish logs.
Check skipped counts and summaries before claiming coverage. If context is
missing, narrow the query. Do not repeat a long run just to recover diagnostics.
