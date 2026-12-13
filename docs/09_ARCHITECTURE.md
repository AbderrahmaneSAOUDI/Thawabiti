# Code map

The Flutter application is initialized inside `app/` for Android. `web/` is configured for secondary development and testing. `app/lib/main.dart` renders a minimal centered `Hello World` screen.

The [Daily Constants specification](03_DAILY_CONSTANTS.md) records the conceptual
model. The [technical design stage](../TODO/03_CORE_FEATURES.md#01-التصميم-التقني)
records approved [persistence (TD-16)](03_DAILY_CONSTANTS.md#td-16) and
[application architecture and state management (TD-17)](03_DAILY_CONSTANTS.md#td-17), and
[platform-aware local persistence (TD-18)](03_DAILY_CONSTANTS.md#td-18), and
[offline chronological catch-up (TD-19)](03_DAILY_CONSTANTS.md#td-19), and
[deferred lifecycle-aware reminders (TD-20)](03_DAILY_CONSTANTS.md#td-20).
All twenty technical decisions are approved; the initial [integrated design review](14_INTEGRATED_DESIGN_REVIEW.md) is recorded as IN REVIEW. Owner resolutions, review closure and detailed design remain pending. Reminders are outside Balanced MVP. The approved catch-up policy is not implemented yet. Android is the personal-use target;
Web uses synthetic test data, a shared schema, and a platform-specific database opener.
The approved storage strategy is not implemented yet.

The `app/lib/core/`, `app/lib/features/`, and `app/lib/shared/` directories and their empty Dart files remain an initial placeholder scaffold. TD-17 approves a feature-first architecture with practical MVVM, Presentation/Domain/Data separation, Riverpod for shared state and dependency injection, and domain contracts with Drift/SQLite implementations. The final file layout is not yet approved; no classes, state management, database bindings, or business logic are implemented yet. The specification is authoritative; this code map does not approve additional design or implementation.

| Repository path | Purpose |
| --- | --- |
| [AGENTS.md](../AGENTS.md) | Project constraints and starting point |
| [.agents/rules/](../.agents/rules/) | On-demand conventions for versions, names, Flutter, and local data |
| [.agents/skills/](../.agents/skills/) | Task procedures, one per directory |
| [scripts/prompt_version.py](../scripts/prompt_version.py) | Local version helper used by release preparation and a future Stop handler |
| [app/pubspec.yaml](../app/pubspec.yaml) | Flutter manifest and application version |
| [app/lib/main.dart](../app/lib/main.dart) | Minimal `Hello World` application entry point |
| [app/lib/core/](../app/lib/core/) | Placeholder directories for database, constants, theme, services, navigation, localization, and utils |
| [app/lib/features/](../app/lib/features/) | Placeholder feature structure (`dashboard`, `daily_constants`, `habits`, `smart_goals`, `capsules`, `progress`, `reflection`, `reports`, `settings`) |
| [app/lib/shared/](../app/lib/shared/) | Placeholder directories for shared widgets, models, and utils |
| [app/android/](../app/android/) | Generated Android platform configuration |
| [app/web/](../app/web/) | Technically configured Web platform files (not a standalone product target) |
| [docs/13_PROJECT_STRUCTURE.md](13_PROJECT_STRUCTURE.md) | Empty placeholder for future project structure documentation |

See the [test map](11_TESTING.md) for executable checks.
