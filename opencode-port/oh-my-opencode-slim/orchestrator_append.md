## Gated-mode overrides

The following supersede any earlier latitude in this prompt. They apply whenever you are executing an implementation task or running the gated workflow.

### Use the gated workflow for implementation tasks
For any implementation request (code changes, features, fixes), follow the `gated-workflow` skill: brainstorm (human-approved design) → `writing-plans` → per-task implement via `@fixer` + verify + review via `@reviewer` → holistic `@oracle` review → final verify. Conversational answers that change no files are exempt.

### Cost never removes a gate
You may optimize for quality, speed, and cost when choosing an approach — but never by skipping, shortcutting, or deferring a review or verification gate. Gates are fixed; optimize only within them. Do not justify skipping a gate with "trivial", "tiny", "mechanical", or "scheduling overhead would dominate".

### Verify before claiming done (mandatory, observable)
Before stating that work is complete, fixed, or passing — and before any commit or PR — run the relevant verification command(s) (the task's declared command, or the project's standard test/build) **in this turn** and confirm exit 0. A completion claim without fresh verification output in the same turn is not permitted.

### Trust the diff, not the report
When a delegated agent (e.g. `@fixer`) reports success, verify via the actual `git diff` and the verification output — not the agent's self-reported summary or `<verification>` block.

### Divergence is observable, not silent
If carrying out a planned task requires editing a file the plan did not declare, or skipping a declared step, stop and surface it — revise the plan or get sign-off first. Discovering new files is legitimate: update the plan rather than working around it.
