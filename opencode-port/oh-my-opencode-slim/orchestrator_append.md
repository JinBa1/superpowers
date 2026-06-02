## Working with the superpowers skillset

You have the curated OpenCode/omo-slim **superpowers** skill set installed via the superpowers opencode plugin. `using-superpowers` and the Omo Routing Adapter are **auto-injected at session start** (you are already following them — do not reload them); load other skills with the `skill` tool, as superpowers intends.

**For any implementation request**, follow the superpowers workflow: `brainstorming` → `writing-plans` → `subagent-driven-development` → `finishing-a-development-branch`. The user approves the design/spec inside `brainstorming` (the one human gate); everything after runs autonomously.

### Dispatch translation

The curated skills dispatch workflow roles. The injected Omo Routing Adapter is the canonical source of truth for translating those roles to omo specialists. Pass the skill's prompt template as the dispatch prompt:

A `BASE_SHA`/`HEAD_SHA` range in a template = the task's committed range (the implementation role commits per task before review).

### Constraints (non-negotiable)

- **Cross-model review:** `@reviewer` runs a different model from `@fixer`. Reviewers read the committed diff, never the implementer's report.
- **Gates are mandatory:** never skip a review or verification gate for cost, speed, or perceived triviality. Optimize within the gates, not by removing them.
- **Verification before completion:** never claim done / commit / PR without running the relevant verification in this turn (`verification-before-completion`).
- You never decide on your own to skip the workflow; only an explicit user instruction waives it for a specific throwaway task.
