# Thawabiti — Agent Instructions

## 1. Project Identity

- Project name: Thawabiti
- Arabic name: ثوابتي
- Project type: Personal productivity and self-development application.
- Target user: A single personal user.
- Target platform: Android only.

## 2. Technical Constraints

- Use Flutter and Dart.
- Follow a local-first architecture.
- All essential features must work offline.
- Use a local database for persistent storage.
- Firebase and Cloudflare are potential future options for synchronization and backup. Neither is approved yet.
- Use Markdown for project documentation and reports.
- Do not introduce unnecessary technologies or dependencies.

## 3. Development Environment

- Primary IDE: Antigravity.
- Supported development operating systems: Windows 11 and Fedora Linux.
- Do not require Android Studio.
- Do not require macOS or iOS development tools.
- Use a physical Android phone for application testing.
- Prefer command-line development tools.
- Automate development tasks whenever practical.

## 4. Financial Constraints

- The project must remain completely free to develop and operate within its intended personal usage.
- Use free and open-source tools whenever possible.
- Do not introduce paid subscriptions, paid APIs, or paid AI design tools.
- Do not activate billing accounts.
- Do not select services that require payment without explicit user approval.

## 5. Core Project Concepts

The application will revolve around:

- Daily constants.
- Personal habits.
- SMART goals.
- Capsule system.
- Progress tracking.
- Personal reflection.
- Daily, weekly, and monthly reports.

The detailed definitions and business rules must be documented and approved before implementation.

## 6. Documentation Rules

- Documentation must precede implementation.
- Treat approved documents in `docs/` as the primary source of truth.
- Preserve the existing numbered file naming convention.
- Do not invent or silently modify project requirements.
- Record important architectural decisions.
- Clearly distinguish approved decisions from proposals.
- Keep documentation consistent with actual implementation.

## 7. Task Management

- Use the `TODO/` directory to manage development tasks.
- Break large tasks into small, measurable, and verifiable tasks.
- Use Markdown checkboxes.
- Track completed tasks in `TODO/99_COMPLETED.md`.
- Update relevant task files after implementation and verification.
- Never mark an unverified task as completed.

## 8. AI Agent Behavior

- Read AGENTS.md before starting any task.
- Read relevant documentation and TODO files.
- Inspect existing files before modifying them.
- Do not overwrite unrelated work.
- Do not make major architectural decisions without user approval.
- Ask for clarification when essential requirements are missing.
- Prefer simple, maintainable solutions.
- Avoid overengineering.
- Do not claim successful execution or testing without evidence.
- Report blockers, errors, assumptions, and incomplete work.

Start with a path listing and a targeted search. Use the [code map](docs/09_ARCHITECTURE.md)
and [test map](docs/11_TESTING.md) to find relevant files. Load only the matching
[rule](.agents/rules/) or [task skill](.agents/skills/). Skip generated output, caches,
full archives, and unrelated documents during routine work.

## 9. Code Quality

- Follow Dart and Flutter conventions.
- Use clear and descriptive English identifiers.
- Separate business logic from presentation.
- Avoid unnecessary abstractions and duplicated code.
- Prioritize reliability, maintainability, privacy, and offline functionality.
- Never hardcode credentials or secrets.

## 10. Design Principles

- Prioritize simplicity and ease of use.
- Support Arabic and right-to-left layouts.
- Minimize unnecessary user interactions.
- Avoid distracting interface elements.
- Do not require manual design work from the user.
- Do not depend on paid design tools.
- Final design decisions must follow approved project documentation.

## 11. Git and Version Control

- Preserve the existing Git repository.
- Never delete existing Git history.
- Never perform destructive Git operations without approval.
- After each user prompt, Codex and Gemini must follow the [Git workflow rule](.agents/rules/git-workflow.md), unless the user instructs otherwise.
- Maintain CHANGELOG.md for significant project changes.

## 12. Communication

- Communicate with the project owner in Arabic.
- Use English for source code identifiers and technical file names.
- Explain important decisions clearly.
- Report what was changed, verified, and left incomplete.
