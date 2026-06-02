---
name: requesting-code-review
description: Dispatch an independent cross-model reviewer after each implementation task and before completion. Per-task screens go to @reviewer; the whole-implementation review goes to @oracle. Use whenever an implementation task finishes or before claiming work complete.
---

# Requesting Code Review

Dispatch an independent reviewer to catch issues before they cascade. The reviewer is a **different model** from the implementer and receives the **artifact (the diff) + the task's plan** — never your reasoning trace.

## Review topology — when to dispatch which

- **Per task** (after each implementation task, before moving to the next): dispatch **`@reviewer`** (fast, cheap, cross-model) on that task's diff. Mandatory.
- **Whole implementation** (all tasks done, before any completion claim / commit / PR): dispatch **`@oracle`** for the holistic review. Mandatory.
- **High-stakes** (architecture-critical merge): the user may summon **`@council`**. Not auto-triggered.

## How to dispatch — thin and neutral

The reviewer agents carry their own checklist and output format. Your dispatch passes **only the artifact + a neutral goal**. Do **not** add leading questions ("consider whether X is appropriate", "check the typos") — that biases the review. Let the reviewer decide what matters.

1. Get the range:
   ```
   BASE=$(git rev-parse HEAD~1)   # or the task's start commit, or origin/main
   HEAD=$(git rev-parse HEAD)
   ```
2. Dispatch neutrally:
   > `@reviewer` Review the diff `<BASE>..<HEAD>` against the plan for this task (`<plan path or task id>`). Read the diff yourself.

   Holistic pass:
   > `@oracle` Review the full implementation diff `<BASE>..<HEAD>` against the plan (`<path>`).
3. Pass the **plan / task reference** so the reviewer can check alignment. Do **not** paste your own summary of what you did as authoritative — the reviewer reads the diff as the source of truth.

## Act on the verdict

- **FIX** → fix must-fix issues, then proceed (re-review if the fix was substantial).
- **DIVERGENCE** → stop. Revise the plan or get sign-off before continuing.
- **PASS** → proceed.
- Don't argue valid technical feedback. If the reviewer is genuinely wrong, reply with the code/test that proves it — don't just override.

## Independence (non-negotiable)

- Reviewer model ≠ implementer model (configured: `@reviewer` = gpt-5.4-mini, `@fixer` = kimi).
- The reviewer gets the diff + plan, not your reasoning. The diff is the source of truth.
- Do not relay a prior reviewer's verdict into a new review.
