# opencode-port — client-side opencode config (v0 gated workflow)

Version-controlled **source of truth** for the changes deployed into `~/.config/opencode/` to run the automated cross-model gated workflow on `oh-my-opencode-slim`. Edit here, deploy to live. See the design spec (`../docs/superpowers/specs/2026-06-02-omo-slim-superpowers-port-design.md`) and the v0 plan.

## Layout

- **`skills/`** → `~/.config/opencode/skills/`
  - `gated-workflow` — the sequencer: brainstorm → plan → per-task implement+verify+review → holistic review → final verify
  - `brainstorming`, `writing-plans`, `verification-before-completion`, `requesting-code-review`
- **`oh-my-opencode-slim/`** → `~/.config/opencode/oh-my-opencode-slim/` (prompt overrides)
  - `orchestrator_append.md` — gated-mode overrides (follow gated-workflow, cost-never-removes-gate, verify-before-done, trust-diff-not-report, divergence rule)
  - `fixer_append.md` — always run declared verification (closes the skip hole)
  - `reviewer.md` — the cheap cross-model reviewer agent prompt
- **`agents.snippet.json`** — the `agents` block (custom `reviewer`: `gpt-5.4-mini`, read-only) to merge into `~/.config/opencode/oh-my-opencode-slim.json`.

## Deploy

```sh
./opencode-port/deploy.sh     # copies skills + prompt overrides into ~/.config/opencode/
```
Then merge `agents.snippet.json`'s `agents` block into `~/.config/opencode/oh-my-opencode-slim.json` (one-time; deploy.sh prints the reminder). Restart opencode; `bunx oh-my-opencode-slim@beta doctor` should pass.

## Notes

- **v0 = prose-only enforcement, no hooks.** Gates are disposition, enforced by the orchestrator/agent prompts and the human at the intent gate. v1 (companion plugin) adds mechanical enforcement — see the spec §4–§5.6.
- **Reviewer model must differ from the implementer** (fixer). Default: `openai/gpt-5.4-mini` reviewer vs `kimi-for-coding` fixer.
- **Reviewer read-only is prompt-enforced** in v0 (the prompt forbids writes; the probe confirmed read-only behavior) — not a hard config tool-gate. Hard tool-gating is a v1 item (omo custom-agent config exposes no `tools` field; needs an opencode permission mechanism).
- Secrets live only in the user's live `oh-my-opencode-slim.json`, never here — this dir stores only the `agents` snippet, not the full config.
