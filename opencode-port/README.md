# opencode-port — client-side adaptation of superpowers for oh-my-opencode-slim

A **faithful** port: the 14 superpowers skills install **verbatim** via the
official superpowers opencode plugin; the **only** adaptation lives in this
client-side layer, which tells `oh-my-opencode-slim` (omo) how to drive
superpowers. Nothing in the skills themselves is edited.

The adaptation is two things:
1. **Agent-gated review** — superpowers' subagent dispatches route to omo
   specialists across models: per-task reviewer → `@reviewer` (cheap, a
   different model from the implementer), holistic → `@oracle`, high-stakes →
   `@council`. The one **human** gate (intent/design approval) stays inside
   `brainstorming`.
2. **Routing without touching the skills** — the skills stay verbatim; the
   "which omo agent reviews" decision lives here, in the orchestrator prompt
   append, so the orchestrator is inclined to route correctly.

## How skills are delivered (NOT from this dir)

Skills ship via the superpowers opencode plugin, added to **both** plugin
arrays in `~/.config/opencode/`:

```json
// opencode.json AND tui.json
"plugin": [ ..., "superpowers@git+https://github.com/JinBa1/superpowers.git#main" ]
```

The plugin (`.opencode/plugins/superpowers.js` in the superpowers repo):
- `config` hook → pushes the repo's `skills/` onto `config.skills.paths` (all
  14 skills discovered verbatim, no file copies);
- `experimental.chat.messages.transform` hook → injects `using-superpowers`
  (+ a `Task → @mention` tool-mapping) into the first user message each session
  — the opencode equivalent of Claude Code's SessionStart auto-load.

`#main` tracks the fork's `main` (currently a verbatim mirror); bump it when you
pull upstream. Point it at `obra/superpowers.git` instead for upstream-direct.

## This dir (client adaptation only)

- **`oh-my-opencode-slim/`** → `~/.config/opencode/oh-my-opencode-slim/` (omo file-based prompt overrides)
  - `orchestrator_append.md` — appended to the orchestrator prompt: run the
    superpowers workflow; translate `Task(general-purpose)` dispatches → omo
    agents (implementer→`@fixer`, per-task reviewer→`@reviewer`, holistic→
    `@oracle`, high-stakes→`@council`); cross-model + mandatory-gate constraints.
  - `fixer_append.md` — appended to the fixer (implementer): always run the
    task's declared verification before reporting completion.
  - `reviewer.md` — full prompt for the custom `@reviewer` agent: generic
    cross-model read-only reviewer that runs whatever review template the skill
    hands it (spec-compliance / code-quality) against the committed diff.
- **`agents.snippet.json`** — the `agents` block defining the custom `reviewer`
  agent (`openai/gpt-5.4-mini`, read-only). Merge into
  `~/.config/opencode/oh-my-opencode-slim.json`.

## Deploy

```sh
./opencode-port/deploy.sh     # copies prompt overrides into ~/.config/opencode/
```

Then do the two one-time manual edits deploy.sh prints: add the plugin entry to
`opencode.json` **and** `tui.json`, and merge `agents.snippet.json`'s `agents`
block into `oh-my-opencode-slim.json`. Restart opencode; `bunx
oh-my-opencode-slim@beta doctor` should pass and "Tell me about your
superpowers" should list the skills.

## Notes

- **v0 = prose-only gate enforcement, no enforcement hooks.** The superpowers
  plugin's hooks only handle skill *loading*; the review/verification *gates*
  are prose (skill bodies + the prompt appends). v1 may add mechanical
  enforcement, scoped by what v0 leaks. See the design spec and v0 plan in
  `../docs/superpowers/`.
- **Reviewer model must differ from the implementer** (fixer). Default:
  `openai/gpt-5.4-mini` reviewer vs `kimi-for-coding` fixer.
- **Reviewer read-only is prompt-enforced** in v0 (the prompt forbids writes;
  a probe confirmed read-only behavior) — not a hard config tool-gate. Hard
  tool-gating is a v1 item (omo custom-agent config exposes no `tools` field).
- Secrets live only in the user's live `oh-my-opencode-slim.json`, never here —
  this dir stores only the `agents` snippet, not the full config.
