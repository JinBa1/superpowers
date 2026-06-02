---
name: writing-plans
description: Use when you have an approved spec, before touching code. Produces a bite-sized, no-placeholder implementation plan with a per-task schema (allowed files, verification commands) that the gated workflow and reviewers consume.
---

# Writing Plans

Write a comprehensive implementation plan: which files each task touches, the actual code, how to test it — as bite-sized tasks. DRY, YAGNI, TDD, frequent commits. Assume the implementer is skilled but knows neither this codebase nor the domain.

**Save to:** `docs/superpowers/plans/YYYY-MM-DD-<feature>.md`

## Per-task schema (required — the gated workflow + reviewer + verification gate read this)

Every task MUST declare:
- **Files** — exact paths to create/modify, as an explicit **allowed-files list**. The divergence rule checks edits against this. Discovering a new file later means *revise the plan*, not work around it.
- **Verify** — the exact verification command(s) that prove the task done (e.g. `pytest tests/x_test.py -v`) + expected result. The verification gate runs only these.
- **Task ID** — stable id for tracking and review reference.

## Task structure

````
### Task N: <name>  (id: TN)
**Files:** create `path/to/file.py`, modify `path/to/existing.py:120-145`, test `tests/test_x.py`
**Verify:** `pytest tests/test_x.py -v` → expected: PASS

- [ ] Step 1: Write the failing test
```python
def test_behavior():
    assert fn(x) == expected
```
- [ ] Step 2: Run it, confirm it fails
- [ ] Step 3: Minimal implementation (show the code)
- [ ] Step 4: Run the test, confirm pass
````

> **Commit timing:** do NOT commit inside the task. Commit only **after** the per-task `@reviewer` review passes (gated-workflow step 3c) and final verification — so the per-task review runs on the uncommitted working-tree diff.

## No placeholders

Every step contains the actual content. Never "TBD", "implement later", "add appropriate error handling", "similar to Task N", or steps that say *what* without showing *how*. Any type/function referenced must be defined in some task.

## Self-review (inline — not a subagent)

After writing the plan, check it against the spec with fresh eyes:
1. **Spec coverage** — every requirement maps to a task; list gaps.
2. **Placeholder scan** — fix any.
3. **Type/name consistency** — signatures and names match across tasks.

Fix inline; no re-review.

> v0: plan-level cross-model review is **deferred** (it is ground-truth-free; superpowers' own data showed no gain for same-model plan review). Inline self-review only. The cross-model gates run at code-review time, where a real diff exists.

## Execution handoff

Default to **subagent-driven** execution: the orchestrator dispatches `@fixer` per task, with per-task `@reviewer` review (see the `requesting-code-review` skill). No execution-mode question in automated mode. Then proceed via the gated-workflow skill.
