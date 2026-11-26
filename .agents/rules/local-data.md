---
trigger: model_decision
description: Load when changing local storage, data diagnostics, or offline behavior.
---

# Local data

Keep essential reads and writes available in airplane mode, including after
restarting the app. Preserve existing records and identifiers across updates.
Document schema changes in [the database document](../../docs/08_DATABASE.md)
and test upgrades from an old database fixture using the
[database migration skill](../skills/database-migration/SKILL.md).

Log operation names and non-sensitive error codes. Exclude personal values,
reflections, SQL parameters, and raw exception messages that may contain them.
