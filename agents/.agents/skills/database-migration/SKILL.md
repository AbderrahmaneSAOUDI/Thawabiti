---
name: database-migration
description: Implement and verify a persistence schema upgrade.
---

Map old and new fields, defaults, invariants and supported upgrade paths.
Use transactions when supported and plan recovery. Test a disposable old
fixture, counts, IDs, relations, retry after interruption and reopen. Never
run on live data without authorization. Follow [data rules](../../rules/local-data.md).
