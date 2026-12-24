---
name: efficient-checks
description: Run verbose local tests, builds or audits with bounded output. Skip for interactive commands, secrets and short reads.
---

Run `python3 scripts/brief.py COMMAND ARGS...` from root or
`python3 ../scripts/brief.py flutter test --no-pub` from app/ (Windows uses
`py -3`). Use --no-pub only with current dependencies. Run gates separately.
The helper merges stdout and stderr, returns the command status and shows
the tail. For clipped failures inspect the private temporary log with a
targeted search and short ranges, then remove that log. Never publish logs.
Check skipped counts and summaries before claiming coverage. If context is
missing, narrow the query. Do not repeat a long run just to recover diagnostics.
