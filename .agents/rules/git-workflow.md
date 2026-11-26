---
trigger: always_on
description: Commit and push each completed Codex or Gemini prompt.
---

# Git workflow

For each user prompt, Codex and Gemini must commit the changes made for that
prompt and push the commit to the current branch's GitHub upstream after the
work and appropriate verification are complete. The user's instructions for a
particular prompt take precedence, including a request not to commit or push.

Use the [scoped commit procedure](../skills/scoped-commit/SKILL.md). Preserve
unrelated staged and unstaged changes, and do not include them in the commit.
Do not create an empty commit when the prompt produces no repository changes.
Use a normal push; never force-push or rewrite history. If the branch has no
GitHub upstream, the push fails, or unrelated commits would also be pushed,
stop and report the situation instead of guessing or pushing unrelated work.
Report the commit and push results, along with any incomplete verification.
