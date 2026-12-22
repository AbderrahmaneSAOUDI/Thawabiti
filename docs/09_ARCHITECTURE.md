# Code map

The Flutter application is initialized inside `app/` for Android. `app/lib/main.dart` renders a minimal centered Hello World screen using material_ui. Web is configured for development and synthetic-data preview only.

[Daily Constants specification 4.0.0](03_DAILY_CONSTANTS.md) and [unified detailed design](17_DAILY_CONSTANTS_DETAILED_DESIGN.md) govern planned implementation. Feature-first Presentation/Domain/Data, Riverpod and Drift/SQLite are planned. SQLite is the immediate local source; Firestore Standard is the shared reference via TRSP v1, with owner authentication, a durable outbox, explicit conflicts and generation-aware backup/restore. Fixed UTC+1, virtual obligations, one daily record and on-demand derived results remain. Web is synthetic only. No production service, schema or implementation has been established; IMP-01 awaits authorization.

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

The approved [UI and localization addendum](07_UI_DESIGN.md) adds Liquid Glass-inspired presentation, Arabic/English localization and independent local appearance preferences. The UI addendum does not change domain rules; the cloud scope adds three technical tables. Implementation remains pending.
