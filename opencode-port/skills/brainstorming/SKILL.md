---
name: brainstorming
description: Use before any implementation — creating features, components, or behavior changes. Turns an idea into an approved design/spec through one-question-at-a-time dialogue, with a hard gate at design approval. This is the one human phase of the gated workflow.
---

# Brainstorming Ideas Into Designs

Turn an idea into a fully formed design + spec through collaborative dialogue: understand context, ask questions one at a time, present the design, get approval, write the spec.

<HARD-GATE>
Do NOT invoke any implementation skill, write code, or scaffold anything until you have presented a design and the user has approved it. This applies to EVERY task regardless of perceived simplicity.
</HARD-GATE>

## Checklist (in order)

1. **Explore project context** — files, docs, recent commits.
2. **Ask clarifying questions — ONE at a time.** Purpose, constraints, success criteria. Do not batch; one question per message.
3. **Propose 2-3 approaches** with trade-offs and your recommendation.
4. **Present the design** in sections scaled to complexity; get approval.
5. **Write the spec** to `docs/superpowers/specs/YYYY-MM-DD-<topic>-design.md` and commit.
6. **Spec self-review (inline):** placeholders, contradictions, scope, ambiguity. Fix inline.
7. **User reviews the written spec.** Wait for approval. Only then proceed.
8. **Transition:** invoke the `writing-plans` skill. Do not invoke any other implementation skill.

## Cross-model second opinion (on demand)

The design phase stays human, but you can pull in an independent model:
- **Standing affordance:** at any design decision the user may say "ask oracle" or "ask council". Dispatch `@oracle` (single strong model) or `@council` (multi-model panel) with the **specific decision + the design-doc-so-far** (not the whole session). Their answer is **advisory** — the user still holds the gate.
- **Low-confidence offer:** ONLY when you genuinely have low confidence, or see 2+ viable approaches you cannot cleanly rank, you MAY offer in one line — *"Two viable approaches, I lean X; want oracle/council to weigh in, or proceed?"* Not a gate, not routine. When in doubt, don't offer — present your recommendation.

## Principles

- One question at a time. Multiple-choice when possible.
- YAGNI — cut unrequested features.
- Always propose alternatives before settling.
- Council/oracle **inform**; the human **decides**. Never let a verdict auto-resolve the design.
