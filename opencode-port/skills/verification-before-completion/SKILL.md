---
name: verification-before-completion
description: Use when about to claim work is complete, fixed, or passing, and before committing or creating PRs. Requires running verification and confirming output before any success claim — evidence before assertions, always.
---

# Verification Before Completion

Claiming work is complete without verification is dishonesty, not efficiency.

**Core principle:** Evidence before claims, always.

## The Iron Law

```
NO COMPLETION CLAIMS WITHOUT FRESH VERIFICATION EVIDENCE
```

If you have not run the verification command in this turn, you cannot claim it passes.

## The Gate

Before claiming any status or expressing satisfaction:
1. **IDENTIFY** the command that proves the claim (the task's declared verification command, or the project's test/build).
2. **RUN** it — full, fresh, in this turn.
3. **READ** the full output, check the exit code, count failures.
4. **VERIFY** the output confirms the claim. If NO → state the actual status with evidence. If YES → state the claim *with* the evidence.

Skipping a step is lying, not verifying.

## Common false claims

| Claim | Requires | Not sufficient |
|---|---|---|
| Tests pass | test command: 0 failures | "should pass", a previous run |
| Build succeeds | build exit 0 | linter passed |
| Bug fixed | original-symptom test passes | code changed, assumed fixed |
| `@fixer` completed | `git diff` shows the change + verification output | the agent's success report / `<verification>` block |
| Requirements met | line-by-line check vs the plan | tests pass |

## Red flags — STOP

- "should", "probably", "seems to"
- Expressing satisfaction before verifying ("Done!", "Perfect!")
- About to commit/push/PR without running verification
- Trusting a delegated agent's success report
- "just this once" / "I'm confident"

## Delegated agents

When `@fixer` (or any subagent) reports success, verify independently via `git diff` + re-running the declared verification — **never** trust the report or its `<verification>` block.

## Bottom line

Run the command. Read the output. THEN claim the result. No exceptions.
