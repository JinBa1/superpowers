---
name: requesting-code-review
description: Dispatch independent cross-model reviewers per task (spec-compliance then code-quality) and a holistic review before finishing. Per-task reviews go to @reviewer; the whole-implementation review goes to @oracle. Faithful to superpowers' two-stage per-task review.
---

# Requesting Code Review

Dispatch an independent reviewer to catch issues before they cascade. The reviewer is a **different model** from the implementer and receives the **committed diff + the task spec** — never your reasoning trace, and never trusting the implementer's report (it reads the actual code).

## Review topology — superpowers two-stage, on the committed diff

`@fixer` commits each task before review. Then, per task, in order:
- **Stage 1 — Spec-compliance** (`@reviewer`): built exactly the task — nothing missing, extra, or misunderstood? Mandatory. Must pass before stage 2.
- **Stage 2 — Code-quality** (`@reviewer`): correctness, tests, structure, smells. Mandatory. Only after spec-compliance passes.
- **Whole implementation** (all tasks done): **`@oracle`** holistic review. Mandatory.
- **High-stakes** (architecture-critical merge): the user may summon **`@council`**. Not auto-triggered.

Each stage loops: reviewer finds issues → `@fixer` fixes → re-review until clean.

## How to dispatch — thin, neutral, on the committed range

The reviewer carries its own checklist. Pass **only the artifact + a neutral goal** — no leading questions.

1. Get the committed range. `BASE` = the commit before this task began (capture it before dispatching `@fixer`, or use `HEAD~1` if the task is a single commit); `HEAD` = the current commit (after `@fixer` committed):
   ```
   BASE=<commit before the task>     # e.g. captured before implementation, or HEAD~1
   HEAD=$(git rev-parse HEAD)
   ```
2. Dispatch, in order:
   > **Stage 1** — `@reviewer` Spec-compliance review of `git diff <BASE>..<HEAD>` against the task spec (`<task id / plan path>`). Built exactly the task — missing / extra / misunderstanding? Read the committed code, not my report.

   > **Stage 2** (after Stage 1 passes) — `@reviewer` Code-quality review of `git diff <BASE>..<HEAD>` (correctness, tests, structure, smells).

   Holistic (after all tasks):
   > `@oracle` Review the full implementation diff `git diff <branch-base>..HEAD` against the plan (`<path>`).
3. Pass the **task spec / plan reference** so the reviewer can check alignment. The committed diff is the source of truth — do **not** paste your own summary as authoritative.

## Act on the verdict

- **Spec-compliance ❌ (missing/extra/misunderstanding)** → `@fixer` fixes → re-run Stage 1. Don't proceed to Stage 2 until ✅.
- **Code-quality issues** → fix Critical + Important → re-review.
- Don't argue valid technical feedback; if the reviewer is genuinely wrong, reply with the code/test that proves it.

## Independence (non-negotiable)

- Reviewer model ≠ implementer model (configured: `@reviewer` = gpt-5.4-mini, `@fixer` = kimi).
- The reviewer reads the committed code, not your reasoning or the implementer's report.
- Do not relay a prior reviewer's verdict into a new review.
