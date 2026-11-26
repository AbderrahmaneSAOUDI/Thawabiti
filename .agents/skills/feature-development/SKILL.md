---
name: feature-development
description: Load when implementing an approved feature or behavior change from a Thawabiti TODO item.
---

# Develop a feature

1. Find the relevant approved requirement in `docs/` and the corresponding checkbox in `TODO/`. Resolve missing product decisions with the owner before implementing the affected behavior.
2. Define one observable acceptance check with a starting state, action, and expected result. Use the [code map](../../../docs/09_ARCHITECTURE.md) to locate the existing entry point and its callers.
3. Implement the smallest change that works through that entry point. Apply the relevant [file naming](../../rules/file-naming.md), [Flutter](../../rules/flutter-quality.md), or [storage](../../rules/local-data.md) rule.
4. Run the acceptance check and [verify the change](../verify-changes/SKILL.md). Update the task checkbox and [completed work](../../../TODO/99_COMPLETED.md) only for verified outcomes.
