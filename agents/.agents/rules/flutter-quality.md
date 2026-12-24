---
trigger: model_decision
description: Load when implementing or reviewing Flutter widgets, feature logic, or data boundaries.
---

# Flutter quality

Group code by feature. Widgets display state and collect input. Keep decisions
and state transitions in testable Dart code. Put database operations behind
a narrow interface that exposes only what the feature needs. Extract a shared
component when a second caller actually needs the same behavior.

Use directional padding and alignment. Exercise Arabic RTL, long labels and
large text in a narrow viewport. Let labels wrap where space is limited.
Dispose controllers, focus nodes and subscriptions owned by the widget or
view model. Guard asynchronous UI updates after disposal.
