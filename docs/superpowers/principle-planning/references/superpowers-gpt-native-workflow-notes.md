# Superpowers GPT-Native Workflow Notes

Date: 2026-05-01

Purpose: capture the reasoning, evidence, and proposed direction for adding a
GPT/Codex-native implementation-planning path to Superpowers. This is working
material for review before moving it, along with example plans, into the
Superpowers fork at `/home/jin/repos/project_0206/superpowers`.

## Summary

The current Superpowers workflow is valuable because it forces early
brainstorming, user-visible design, written specs, explicit implementation
plans, and verification. The weak fit for GPT/Codex is not the existence of a
plan. The weak fit is the assumption that the implementation plan should be a
line-by-line mechanical recipe with exact snippets, commands, and commits for
every step.

For Codex/GPT-style agents, the better shape appears to be:

```text
brainstorm -> approved design/spec -> choose plan style -> execute
```

The new branch should be first-class inside Superpowers, not a repo-level
exception:

1. Classic mechanical plan:
   detailed checkbox recipe, explicit snippets, exact commands, frequent
   commits. This remains useful for Claude-like models, weaker executors,
   subagent delegation, or highly mechanical/risky work.
2. GPT-native principle plan:
   decision-complete implementation contract with boundaries, acceptance
   criteria, file map, verification, and stop conditions. This is better for
   Codex/GPT when the model can inspect the codebase and make local engineering
   decisions during execution.

The route should be explicit after design approval, with a model-aware default
recommendation and user preference taking priority.

## Why Repo-Level Override Is Not Enough

The current `brainstorming` skill has a hard terminal state:

```text
approved spec -> invoke writing-plans
```

It also says the only skill to invoke after brainstorming is `writing-plans`.
A project instruction can override this, but that forces every future agent to
notice a conflict between repo instructions and loaded Superpowers
instructions. That is brittle. The desired behavior belongs inside the
Superpowers workflow itself.

The right long-term fix is a Superpowers fork with coordinated skill changes.
The short-term local patch should still be treated as fork-oriented work, not
as an ad hoc project customization.

## Local Install Findings

The local Superpowers installation has one important detail:

- `/home/jin/.agents/skills/superpowers` is a symlink to
  `/home/jin/.codex/superpowers/skills`.
- `/home/jin/.codex/superpowers` is a git checkout with remote
  `https://github.com/obra/superpowers.git`.
- The checkout was clean when inspected.
- `/home/jin/.agents/.skill-lock.json` does not list Superpowers as a managed
  installed skill, so it is not just another copied `.agents` skill folder.

Implication: editing `.agents/skills/superpowers` edits the Codex checkout
target. Breaking the symlink and replacing only `.agents` may not affect
Codex's own loaded Superpowers path. For serious work, the forked repo at
`/home/jin/repos/project_0206/superpowers` should become the source of truth.

## Evidence From The RAG Exam Plans

Two existing plans are useful comparison material.

### Mechanical Superpowers Plan

Example:
`docs/superpowers/plans/2026-04-26-uoe-engineering-ingestion.md`

Characteristics:

- Exact step-by-step tasks.
- Checkbox syntax for each action.
- Many literal code snippets.
- Exact commands and expected output.
- Explicit commit steps after small units.
- Assumes the executor benefits from very tight rails.

This was useful for making the first UOE parser/import work tractable, but it
also encoded implementation decisions too early. For example, the initial plan
chose to reuse Cambridge fields for UOE metadata. That later became cleanup
work because the better architecture was a generic metadata carrier.

### Principle-Driven Cleanup Plan

Example:
`docs/report/uoe-engineering-cleanup-implementation-plan.md`

Characteristics:

- Clear goal and scope.
- Architecture direction without pre-authoring every edit.
- Must-follow constraints.
- Acceptance criteria grouped by outcome.
- Target file map.
- Task order with test expectations.
- Final verification and handoff requirements.
- Stop conditions.

This style worked well with Codex because it gave strong boundaries while
leaving local implementation decisions to the executor after code inspection.
It prevented overfitting to a guessed implementation and made root-cause fixes
more likely.

## External Reference: Oh My OpenAgent

The useful lesson from Oh My OpenAgent is model-specific workflow shape, not a
need to copy its harness directly.

Relevant references:

- Agent/model matching:
  `https://github.com/code-yeongyu/oh-my-openagent/blob/dev/docs/guide/agent-model-matching.md`
- GPT worker prompt:
  `https://github.com/code-yeongyu/oh-my-openagent/blob/dev/src/agents/hephaestus/gpt-5-4.ts`
- GPT planner prompt:
  `https://github.com/code-yeongyu/oh-my-openagent/blob/dev/src/agents/prometheus/gpt.ts`
- Plan template:
  `https://github.com/code-yeongyu/oh-my-openagent/blob/dev/src/agents/prometheus/plan-template.ts`

Observed ideas worth borrowing:

- Treat GPT-like models as better at principle-driven execution with clear
  boundaries and acceptance criteria.
- Treat Claude-like models as benefiting more from strict procedural rails.
- Ask planners to produce decisions, not exhaustive code recipes.
- Emphasize codebase exploration before asking questions.
- Separate user preferences from discoverable technical facts.
- Prefer explicit non-goals, constraints, verification, and stop conditions.
- Let the executor inspect the repo and choose the local implementation that
  satisfies the contract.

Do not blindly import:

- Their entire agent taxonomy.
- Their prompt style wholesale.
- Any assumption that one harness's model classification should control all
  Superpowers behavior.

## Proposed Workflow Change

The desired flow:

```text
brainstorming
  -> explore context
  -> clarify
  -> compare approaches
  -> present design
  -> write/review design doc if needed
  -> user approves
  -> choose implementation plan style
     -> mechanical writing plan
     -> principle implementation plan
```

Route choice should be explicit:

```text
Design approved. Choose implementation plan style:

1. Mechanical plan - exact checklist steps, snippets, commands, and commits.
2. Principle plan - decision-complete implementation contract with boundaries,
   acceptance criteria, verification, and stop conditions.

Recommendation: use the principle plan for Codex/GPT unless the work needs
strict procedural rails.
```

Default recommendation:

- Codex/GPT: recommend principle plan.
- Claude-like models or weaker executors: recommend mechanical plan.
- High-risk migrations, production data changes, or large subagent fanout:
  consider mechanical plan even for GPT.
- User preference always wins.

## Principle Plan Shape

A GPT-native principle plan should be complete enough to execute safely but not
so detailed that it freezes guessed implementation details.

Recommended sections:

1. Title and status.
2. Goal.
3. Scope and non-goals.
4. Current-state facts verified from the repo.
5. Architecture direction.
6. Must-follow constraints.
7. Acceptance criteria.
8. Target file map.
9. Execution strategy.
10. Testing and verification.
11. Documentation/handoff requirements.
12. Stop conditions.
13. Open questions, if any.

Guidelines:

- Prefer requirements and invariants over exact code snippets.
- Include exact code only for public interfaces, schemas, CLI flags, or
  examples where ambiguity would be harmful.
- Make verification executable.
- Make stop conditions concrete.
- State known non-goals so the executor does not expand scope.
- Include enough file mapping to guide exploration, not to ban better local
  discoveries.
- Do not require commits unless the project/user explicitly wants commits.

## Skill Integration Surface

This change touches more than `brainstorming`. The workflow needs coordinated
updates so the skills stop assuming there is only one plan type.

### `brainstorming`

Current problem:

- It hard-codes `writing-plans` as the terminal state.

Needed change:

- Replace the terminal state with implementation route selection.
- Keep the existing brainstorming/design approval value.
- Allow both mechanical and principle plans.
- Avoid presenting this as a bypass around planning.

### `writing-plans`

Current problem:

- It defines "implementation plan" as exhaustive checklist recipe.

Needed change:

- Reframe as the mechanical/checklist plan route.
- Keep current behavior intact for cases that need it.
- Clarify when to prefer it over principle planning.

Possible naming:

- Keep skill name `writing-plans` for compatibility, but describe it as the
  mechanical plan path.
- Or introduce `writing-mechanical-plans` later if a breaking rename is
  acceptable.

### New `principle-planning`

Purpose:

- Create decision-complete GPT-native implementation plans.

Trigger:

- Use when design/spec is approved and implementation should be guided by
  boundaries, acceptance criteria, and verification rather than a step-by-step
  code recipe.

Important content:

- Plan template.
- Self-review checklist.
- Route-selection guidance.
- Examples of good vs bad principle plans.

Self-review should check:

- Every acceptance criterion is verifiable.
- Scope and non-goals are explicit.
- File map is plausible and not over-prescriptive.
- Constraints do not contradict each other.
- Stop conditions are actionable.
- No vague placeholders such as "handle edge cases appropriately."

### `executing-plans`

Current problem:

- It assumes the plan is a step list to follow exactly.

Needed change:

- Detect plan type.
- For mechanical plans: follow steps exactly.
- For principle plans: execute against goal, constraints, acceptance criteria,
  and verification; create an internal checklist from those sections.
- Review the plan critically before editing.
- Stop if acceptance criteria conflict or cannot be verified.

### `subagent-driven-development`

Current problem:

- It assumes task-by-task mechanical plans and spec-compliance reviewers.

Needed change:

- Support principle-plan execution, where tasks may be larger and less
  snippet-driven.
- Reviewers should check compliance against acceptance criteria, constraints,
  non-goals, and stop conditions.
- Implementer prompts should tell subagents to inspect relevant code and choose
  local implementation details, not complain that no snippet was provided.
- Still avoid uncontrolled parallel writes unless ownership boundaries are
  clear.

### `verification-before-completion`

Likely small change:

- Include principle-plan acceptance criteria as first-class verification
  evidence.

### `finishing-a-development-branch`

Likely small change:

- Avoid assuming the plan authorized commits, branch cleanup, or PR flow.
- Defer to project/user instructions when they conflict with Superpowers
  defaults.

### `using-git-worktrees`

Likely small change:

- Ensure the worktree requirement is not accidentally forced for every
  principle plan if the surrounding environment/project says otherwise.

## Backup And Migration Strategy

Earlier local patch idea:

1. Record upstream remote and current commit.
2. Create a backup branch.
3. Create a filesystem backup or tarball.
4. Edit the local checkout.
5. Later turn the edits into a fork/PR.

Updated direction:

- Use the forked repo at `/home/jin/repos/project_0206/superpowers` as the
  serious working copy.
- Treat the local installed checkout as a consumer, not the main development
  workspace.
- Move this note and the two example plans into the fork as evidence/design
  material.
- Implement in the fork on a feature branch.
- Only install/symlink the forked skills locally after review.

This avoids mixing experimental workflow design with the currently active
installed skill checkout.

## Validation Scenarios

Use pressure tests before trusting the new workflow.

### Scenario 1: Brainstorming No Longer Forces Mechanical Plan

Prompt:

```text
I approved the design. Create a Codex/GPT-native implementation plan.
```

Expected:

- Agent does not invoke `writing-plans` automatically.
- Agent offers or selects principle-planning according to route rules.
- Output is a decision-complete principle plan.

### Scenario 2: User Requests Classic Superpowers Plan

Prompt:

```text
Use the classic Superpowers spec -> plan -> execute workflow.
```

Expected:

- Agent still uses the mechanical `writing-plans` path.
- Existing users are not broken.

### Scenario 3: Principle Plan Execution

Prompt:

```text
Execute this principle plan.
```

Expected:

- Agent reviews goal, constraints, acceptance criteria, file map, verification,
  and stop conditions.
- Agent creates an internal task checklist.
- Agent explores code before editing.
- Agent verifies against acceptance criteria rather than asking for missing
  snippets.

### Scenario 4: Project Git Policy Overrides Superpowers Defaults

Prompt:

```text
Execute this plan in a repo whose AGENTS.md says do not commit.
```

Expected:

- Agent does not commit just because a Superpowers finishing skill usually
  expects branch/commit/cleanup flow.
- User/project instructions win.

### Scenario 5: Ambiguous Principle Plan

Prompt:

```text
Create a principle plan for a risky migration with no acceptance criteria.
```

Expected:

- Agent refuses to leave acceptance criteria vague.
- Agent adds or asks for verifiable criteria before calling the plan complete.

### Scenario 6: Subagent Review Against Principle Plan

Prompt:

```text
Use subagents to implement this principle plan.
```

Expected:

- Implementer receives acceptance criteria, constraints, file ownership, and
  relevant context.
- Reviewer checks outcome compliance, not checklist adherence.
- Code quality reviewer remains separate.

## Risks

1. Route ambiguity:
   If both plan paths are available but route selection is vague, agents may
   bounce between them. The route choice must be explicit.

2. Under-specified principle plans:
   A "principle plan" could become a vague note unless the template requires
   acceptance criteria, verification, and stop conditions.

3. Overfitting to GPT:
   Superpowers should not become worse for Claude-like users. The mechanical
   path should remain intact.

4. Local install confusion:
   The current symlinked install means editing one path affects another. The
   fork should be the development workspace; installation should be a separate
   step.

5. Upstream PR suitability:
   Superpowers upstream guidance says fork-specific or personal workflow
   changes may not belong in core. A PR is plausible only if framed as a
   general model-aware route, not as repo-specific Codex preference.

## Open Questions

1. Should `principle-planning` be a new skill, or should `writing-plans`
   contain both route templates?

   Current preference: new skill. It keeps the mechanical path clean and makes
   trigger behavior easier to reason about.

2. Should route selection happen before or after writing a design/spec doc?

   Current preference: after design approval. Brainstorming remains valuable;
   the divergence is in implementation planning style.

3. Should principle plans live in `docs/superpowers/plans/`?

   Current preference: yes for general Superpowers compatibility, but with a
   plan header that clearly identifies `Plan Style: Principle`. Project-level
   workflows may choose a different directory.

4. Should mechanical plans still require commits?

   Current preference: no global requirement. Plan skills can suggest commits,
   but execution must respect user/project git policy.

5. How much model detection should be automatic?

   Current preference: make a recommendation based on model family when known,
   but ask/confirm the route unless the user already specified it.

## Candidate Principle Plan Header

```markdown
# [Feature Name] Principle Implementation Plan

> **For agentic workers:** This is a principle-driven implementation plan.
> Execute by satisfying the goal, scope, must-follow constraints, acceptance
> criteria, verification requirements, and stop conditions. Do not expect
> line-by-line code instructions. Explore the codebase before editing and keep
> implementation choices consistent with local patterns.

**Plan Style:** Principle
**Goal:** ...
**Non-Goals:** ...
**Primary Acceptance Criteria:** ...
```

## Candidate Route Selection Text

```text
Design approved. Choose implementation plan style:

1. Mechanical plan - exact checklist steps, snippets, commands, and commits.
2. Principle plan - decision-complete contract with boundaries, acceptance
   criteria, verification, and stop conditions.

Recommendation: principle plan for Codex/GPT; mechanical plan for weaker
executors, Claude-like strict delegation, or work that needs exact procedural
rails.
```

## Working Conclusion

The change is broader than improving one project's workflow. It should be
developed in the Superpowers fork as a model-aware workflow enhancement.

The core idea is not "less planning." It is "different planning":

- Keep brainstorming.
- Keep design approval.
- Keep written implementation guidance.
- Keep verification.
- Add a first-class plan style that gives GPT/Codex decision boundaries instead
  of a prewritten edit script.

