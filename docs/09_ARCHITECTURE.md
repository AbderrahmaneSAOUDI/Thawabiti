# Code map

The Flutter application is initialized inside `app/` for Android. `app/lib/main.dart` renders a minimal centered Hello World screen using material_ui. Web is configured for development and synthetic-data preview only.

[Daily Constants specification 3.0.0](03_DAILY_CONSTANTS.md) is authoritative. The owner approved the simplified scope after TSR/PUSR. Feature-first, practical separation of Presentation/Domain/Data, Riverpod and Drift/SQLite remain planned. Single local writer, fixed UTC+1 calendar, virtual obligations, direct daily records and on-demand derived results replace earlier complex designs. No persistent Web storage is required. The existing scaffold and dependencies are not evidence of feature implementation. Final schema and UI details remain pending in [the feature tasks](../TODO/03_CORE_FEATURES.md); no code is authorized by this map.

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

The approved [UI and localization addendum](07_UI_DESIGN.md) adds Liquid Glass-inspired presentation, Arabic/English localization and independent local appearance preferences. No domain or database schema change; implementation remains pending.
