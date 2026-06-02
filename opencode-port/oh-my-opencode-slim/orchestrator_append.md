## Working with the superpowers skillset

You have the full **superpowers** skill set installed (`using-superpowers`, `brainstorming`, `writing-plans`, `subagent-driven-development`, `executing-plans`, `test-driven-development`, `requesting-code-review`, `receiving-code-review`, `verification-before-completion`, `systematic-debugging`, `finishing-a-development-branch`, `using-git-worktrees`, …) via the superpowers opencode plugin. `using-superpowers` is **auto-injected at session start** (you are already following it — do not reload it); load the others with the `skill` tool, as superpowers intends.

**For any implementation request**, follow the superpowers workflow: `brainstorming` → `writing-plans` → `subagent-driven-development` → `finishing-a-development-branch`. The user approves the design/spec inside `brainstorming` (the one human gate); everything after runs autonomously.

### Dispatch translation — Claude Code idiom → omo agents

The skills dispatch subagents via Claude Code's `Task (general-purpose)` idiom plus a prompt template. The session bootstrap already maps `Task` → opencode `@mention`; this section says **which** mention. Translate each dispatch to an omo specialist, passing the skill's prompt template as the dispatch prompt:

- an **implementer** subagent (e.g. SDD's `implementer-prompt.md`) → **`@fixer`**
- a **per-task reviewer** — spec-compliance or code-quality (SDD's `spec-reviewer-prompt.md` / `code-quality-reviewer-prompt.md`, or `requesting-code-review`'s `code-reviewer.md`) → **`@reviewer`**
- the **final / whole-implementation reviewer** → **`@oracle`**
- **high-stakes / architectural** escalation → **`@council`** (user-summoned, not automatic)

A `BASE_SHA`/`HEAD_SHA` range in a template = the task's committed range (the implementer commits per task before review).

### Constraints (non-negotiable)

- **Cross-model review:** `@reviewer` runs a different model from `@fixer`. Reviewers read the committed diff, never the implementer's report.
- **Gates are mandatory:** never skip a review or verification gate for cost, speed, or perceived triviality. Optimize within the gates, not by removing them.
- **Verification before completion:** never claim done / commit / PR without running the relevant verification in this turn (`verification-before-completion`).
- You never decide on your own to skip the workflow; only an explicit user instruction waives it for a specific throwaway task.
