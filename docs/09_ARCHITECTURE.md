# Code map

The Flutter application is initialized inside `app/` targeting Android, with `web/` also technically configured during initialization (without expanding product scope beyond Android). `app/lib/main.dart` currently renders a minimal centered `Hello World` screen only.

The `app/lib/core/`, `app/lib/features/`, and `app/lib/shared/` directories and their empty Dart files are an initial unapproved placeholder scaffold; no classes, state management, database bindings, or business logic are implemented yet.

| Repository path | Purpose |
| --- | --- |
| [AGENTS.md](../AGENTS.md) | Project constraints and starting point |
| [.agents/rules/](../.agents/rules/) | On-demand conventions for versions, names, Flutter, and local data |
| [.agents/skills/](../.agents/skills/) | Task procedures, one per directory |
| [scripts/prompt_version.py](../scripts/prompt_version.py) | Local version helper used by release preparation and a future Stop handler |
| [app/pubspec.yaml](../app/pubspec.yaml) | Flutter manifest and application version (`1.2.1+1`) |
| [app/lib/main.dart](../app/lib/main.dart) | Minimal `Hello World` application entry point |
| [app/lib/core/](../app/lib/core/) | Placeholder directories for database, constants, theme, services, navigation, localization, and utils |
| [app/lib/features/](../app/lib/features/) | Placeholder feature structure (`dashboard`, `daily_constants`, `habits`, `smart_goals`, `capsules`, `progress`, `reflection`, `reports`, `settings`) |
| [app/lib/shared/](../app/lib/shared/) | Placeholder directories for shared widgets, models, and utils |
| [app/android/](../app/android/) | Generated Android platform configuration |
| [app/web/](../app/web/) | Technically configured Web platform files (not a standalone product target) |
| [docs/13_PROJECT_STRUCTURE.md](13_PROJECT_STRUCTURE.md) | Empty placeholder for future project structure documentation |

See the [test map](11_TESTING.md) for executable checks.
