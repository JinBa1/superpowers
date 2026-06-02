---
name: gated-workflow
description: The end-to-end disciplined workflow for implementation tasks — brainstorm (human) → plan → per-task implement+commit then two-stage review → holistic review → finish. Use for any implementation request; it sequences the other gate skills and the specialist agents. Faithful to superpowers subagent-driven-development.
---

# Gated Workflow

The disciplined path for implementation work, adapted from superpowers subagent-driven-development. Sequences the gate skills + specialist agents. One human phase (intent); everything downstream automated with cross-model review.

## Sequence

1. **Intent (human) — `brainstorming` skill.** Idea → approved design → committed spec. HARD-GATE: no code until the design is approved. The user holds this gate.
2. **Plan — `writing-plans` skill.** Approved spec → bite-sized plan with the per-task schema (allowed files, verification command, task id). Inline self-review.
3. **Per task (loop):**
   a. **Implement** — dispatch `@fixer` with the task's full text + context + allowed files. `@fixer` implements, writes + runs the declared tests (they must pass), **commits**, and self-reviews. (`fixer_append`: never skip the declared verification before committing.)
   b. **Spec-compliance review** — dispatch `@reviewer` (spec-compliance lens) on the committed task diff: did it build exactly the task — nothing missing, extra, or misunderstood? The reviewer verifies by reading the committed code, **not** the implementer's report. Issues → `@fixer` fixes → re-review until spec-compliant. **Do not start the quality review until spec-compliance passes.**
   c. **Code-quality review** — then dispatch `@reviewer` (code-quality lens) on the committed diff: correctness, tests, structure, smells. Issues → `@fixer` fixes → re-review until approved.
   d. Mark the task complete; next task.
4. **Holistic review** — after all tasks, dispatch `@oracle` on the whole-implementation committed diff (`branch-base..HEAD`). Apply must-fix issues.
5. **Finish** — final verification, then complete the branch.

## Rules (non-negotiable)

- **Gates apply to every implementation task**, regardless of perceived triviality. Never skip on cost/speed grounds.
- **Implementation goes to `@fixer`**, not inline — so the per-task review applies.
- **Spec-compliance before code-quality** — never review quality before spec passes.
- **Review the committed diff** — `@fixer` commits per task; reviews run on the commit, reading the code, not the report.
- **Divergence** is caught by the spec-compliance review (changes outside the task's allowed-files, or missing/extra work) → fix or revise the plan.
- **Independence:** `@reviewer` / `@oracle` get the committed diff + task spec, never your reasoning. Reviewer model ≠ implementer model.
- **Conversational answers** that change no files are exempt.

## Invocation

The orchestrator follows this workflow for every implementation request (directed by its append-prompt) and **never decides on its own to skip the gates**. Only an explicit user instruction can waive them for a specific throwaway task ("skip gates for this").
