---
name: gated-workflow
description: The end-to-end disciplined workflow for implementation tasks — brainstorm (human) → plan → per-task implement+verify+review → holistic review → final verify. Use for any non-trivial implementation request; it sequences the other gate skills and the specialist agents.
---

# Gated Workflow

The disciplined path for implementation work. Sequences the gate skills + specialist agents. One human phase (intent); everything downstream automated with cross-model review.

## Sequence

1. **Intent (human) — `brainstorming` skill.** Idea → approved design → committed spec. HARD-GATE: no code until the design is approved. The user holds this gate.
2. **Plan — `writing-plans` skill.** Approved spec → bite-sized plan with the per-task schema (allowed files, verification command, task id). Inline self-review.
3. **Per task (loop):**
   a. **Implement** — dispatch `@fixer` with the task's bounded spec + allowed files. `@fixer` writes code + tests and runs the declared verification.
   b. **Verify (mechanical)** — confirm the declared verification command ran with exit 0 (`verification-before-completion`). Check `@fixer`'s work via `git diff`, not its self-report.
   c. **Review (cross-model)** — dispatch `@reviewer` on the task's diff (`requesting-code-review`). Act on the verdict: FIX → fix; DIVERGENCE → revise plan; PASS → next task.
4. **Holistic review** — all tasks done → dispatch `@oracle` on the whole-implementation diff. Apply must-fix issues.
5. **Final verify** — run the full verification before any completion claim / commit / PR. No claim without fresh evidence.

## Rules (non-negotiable)

- **Gates apply to every implementation task**, regardless of perceived triviality. Never skip on cost/speed grounds.
- **Implementation goes to `@fixer`**, not inline — so per-task review applies.
- **Divergence is observable:** editing a file not in the task's allowed-files list, or skipping a step → STOP, revise the plan or get sign-off. Never work around silently.
- **Independence:** `@reviewer` / `@oracle` get the diff + plan, never your reasoning. Reviewer model ≠ implementer model.
- **Conversational answers** that change no files are exempt from this workflow.

## Invocation

The orchestrator follows this workflow for every implementation request (directed by its append-prompt) and **never decides on its own to skip the gates**. Only an explicit user instruction can waive them for a specific throwaway task ("skip gates for this") — and only for the work the user designates. Absent that instruction, gates apply.
