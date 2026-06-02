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

1. Determine the review target. Per-task work is usually **uncommitted** at review time (commit comes after review, not during the task). Capture the task's start ref **before** `@fixer` implements:
   ```
   TASK_START=$(git rev-parse HEAD)   # before implementation begins
   ```
   At review time the target is the working-tree diff since then, **including untracked files**:
   ```
   git diff "$TASK_START"        # tracked changes (staged + unstaged)
   git status --porcelain        # list untracked files — the reviewer reads them directly
   ```
   (If the task was already committed, use `git diff "$TASK_START"..HEAD`. For the holistic pass, use the branch base / origin/main.)
2. Dispatch neutrally:
   > `@reviewer` Review the working-tree changes since `<TASK_START>` (run `git diff <TASK_START>`, and read any untracked files) against the plan for this task (`<task id / plan path>`). Read the changes yourself.

   Holistic pass:
   > `@oracle` Review the full implementation diff (`git diff <branch-base>..HEAD`) against the plan (`<path>`).
3. Pass the **plan / task reference** so the reviewer can check alignment; the working-tree/diff is the source of truth — do **not** paste your own summary as authoritative. Verification already ran in the prior step (the mechanical gate), so the reviewer judges code quality + plan-alignment, **not** whether tests executed.

## Act on the verdict

- **FIX** → fix must-fix issues, then proceed (re-review if the fix was substantial).
- **DIVERGENCE** → stop. Revise the plan or get sign-off before continuing.
- **PASS** → proceed.
- Don't argue valid technical feedback. If the reviewer is genuinely wrong, reply with the code/test that proves it — don't just override.

## Independence (non-negotiable)

- Reviewer model ≠ implementer model (configured: `@reviewer` = gpt-5.4-mini, `@fixer` = kimi).
- The reviewer gets the diff + plan, not your reasoning. The diff is the source of truth.
- Do not relay a prior reviewer's verdict into a new review.
