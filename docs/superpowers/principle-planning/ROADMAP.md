# Principle Planning Roadmap

## Current Position

We are exploring a fork-local Superpowers extension, not preparing an upstream
PR yet.

The working hypothesis is:

> Advanced GPT/Codex-style agents can produce equal-quality implementation
> outcomes from principle-driven plans with lower total token cost than from
> mechanical plans, while less capable models may still benefit from strict
> mechanical plans.

This is unproven. Treat it as a testable hypothesis, not a conclusion.

## Near-Term Milestones

1. Define the minimum skill pair:
   - `principle-planning`
   - `executing-principle-plans`
2. Write the skill design before editing `skills/`.
3. Create initial pressure scenarios that test bad principle-plan behavior:
   vague acceptance criteria, missing stop conditions, over-prescriptive file
   maps, and executor improvisation.
4. Dogfood the skills manually in one real project.
5. Record token, cost, quality, and rework observations.
6. Build repeatable eval tasks only after the skill pair is useful manually.

## Later Milestones

1. Compare three workflows:
   - mechanical plan + existing `executing-plans`
   - principle plan + existing `executing-plans`
   - principle plan + new `executing-principle-plans`
2. Evaluate across multiple task types:
   feature work, bugfixes, refactors, risky migrations, and ambiguous requests.
3. Evaluate across model tiers.
4. Decide whether route selection belongs in `brainstorming`.
5. Decide whether subagent-driven execution needs first-class principle-plan
   support.
6. Only after repeated evidence, consider an upstream-facing proposal.

## Evaluation Notes

Primary metric: implementation quality.

Efficiency metrics:

- total tokens
- input/output/cache tokens where available
- cost
- wall time
- turns/tool calls

Quality metrics:

- tests pass
- acceptance criteria satisfied
- no forbidden scope expansion
- no critical reviewer findings
- amount of rework needed

Potential claim to test:

> On advanced models, principle plans are quality-noninferior to mechanical
> plans while reducing median total token cost. On weaker models, mechanical
> plans may remain superior.

## Open Questions

1. What exactly must `principle-planning` require before a plan is complete?
2. What should `executing-principle-plans` do differently from
   `executing-plans`?
3. Should principle plans require commits, or should git policy always be
   delegated to project/user instructions?
4. How should principle-plan execution interact with TDD?
5. What is the smallest repeatable benchmark suite that gives useful signal?
6. What evidence would falsify the hypothesis?
