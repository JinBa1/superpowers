# Principle Planning Working Area

This directory contains working material for a fork-local experiment in
principle-driven implementation planning for Superpowers.

The goal is to develop and evaluate a planning/execution path that keeps
Superpowers' design, review, and verification discipline while using a more
contract-style plan for capable GPT/Codex-style executors.

## Directory Map

- `ROADMAP.md` - current working roadmap and open questions.
- `references/` - raw notes, external references, and reasoning material.
- `case-studies/` - project-specific evidence and examples used for local
  analysis. These are not upstream-ready artifacts by default.
- `evals/` - benchmark design, pressure scenarios, and summarized results.

## Boundaries

- Keep raw or private transcripts out of committed docs unless sanitized.
- Store large or sensitive local material under
  `.private-journal/principle-planning/`.
- Move material into `docs/superpowers/specs/` only after the design is
  coherent enough to review as a Superpowers change.
- Move material into `docs/superpowers/plans/` only after there is an approved
  implementation plan.
