---
name: daily-constants
description: Load when defining or changing daily constants.
---

# Daily constants

Read [approved specification 4.0.0](../../../docs/03_DAILY_CONSTANTS.md) and [feature tasks](../../../TODO/03_CORE_FEATURES.md). Apply the single-user PUSR principles, fixed calendar, Strict evaluation, historical criteria, unlimited correction and immediate lifecycle transitions with current-day protection. The Berlin version calendar is separate. Historical TD/IDR references are not implementation requirements; the new specification governs. Keep changes scoped, test AC01–AC28 as applicable, and follow [feature development](../feature-development/SKILL.md) only when implementation is authorized.

Use the [unified detailed design](../../../docs/17_DAILY_CONSTANTS_DETAILED_DESIGN.md) for cloud scope, Spark-only, distributed deletion and recovery. Never enable billing; each IMP stage requires explicit authorization, individually or within a named authorized batch.
