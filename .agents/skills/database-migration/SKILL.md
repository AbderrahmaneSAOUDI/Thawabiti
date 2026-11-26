---
name: database-migration
description: Load when upgrading the local database schema or verifying an upgrade from an older version.
---

# Migrate a database

1. Read the [database document](../../../docs/08_DATABASE.md), [database tasks](../../../TODO/02_DATABASE.md), and [local data rule](../../rules/local-data.md). Document the old and new schema versions, field mappings, defaults, and any open decisions.
2. Implement each supported upgrade path through the normal database opener. Apply the data changes and schema-version update in one transaction so a failed attempt can be retried.
3. Create a temporary copy of a synthetic fixture written with the old schema. Seed representative records, relationships, and Arabic text. Open the copy with the new code and compare identifiers, values, relationships, and counts with the expected mappings.
4. Reopen the upgraded copy and confirm records remain intact. Exercise rollback and retry after an interrupted upgrade. Record the fixture and test locations in the [test map](../../../docs/11_TESTING.md) when verified.
