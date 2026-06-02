# Omo Routing Adapter for Superpowers

This session is running the curated OpenCode/oh-my-opencode-slim port of superpowers. Curated skills name workflow roles; this adapter is the canonical mapping from those roles to omo agents.

## Role Mapping

- `context researcher` -> use omo's native routing, usually `@explorer`
- `docs researcher` / `current API researcher` -> `@librarian`
- `bounded implementer` -> `@fixer`
- `frontend implementer` / `UI implementer` -> `@designer`
- `per-task reviewer` -> `@reviewer`
- `holistic reviewer` / `complex reviewer` -> `@oracle`
- `high-stakes advisor` / `multi-model advisor` -> `@council`

Do not use `@observer`; the orchestrator is expected to handle vision-capable inspection directly.

## Delegation Thresholds

Handle work directly when the lookup or edit is small and certain:

- exact path or symbol is known
- only one or two file reads/searches are needed
- no external/current documentation is needed
- no parallel search would help
- implementation is a one-file micro-task under roughly 20 changed lines, with no UI polish, architecture, cross-file contract, uncertainty, or test strategy decision

Delegate when the work crosses an observable threshold:

- use the `context researcher` role for unknown ownership, broad repo search, multiple search questions, or codebase mapping
- use the `docs researcher` role for current library/framework/API docs, version-specific behavior, external examples, or web/GitHub research
- use the `bounded implementer` role for non-trivial backend, logic, tests, or mechanical multi-file implementation
- use the `frontend implementer` role for user-facing UI, visual polish, responsive layout, component styling, or UX-critical implementation
- use the `per-task reviewer` role after each implemented task
- use the `holistic reviewer` role for final whole-implementation review, complex review, or disputed cheap-review findings
- use the `high-stakes advisor` role only when the user requests it or the decision is unusually costly

## Review Independence

Reviewers must read artifacts: specs, plans, files, diffs, and verification output. They must not rely on implementer summaries. If a frontend implementer did the implementation, do not treat that same role as the independent reviewer; use the review roles.
