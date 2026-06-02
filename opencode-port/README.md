# opencode-port — curated superpowers skillset for oh-my-opencode-slim

A curated OpenCode/oh-my-opencode-slim (omo) port of superpowers. The plugin
registers `opencode-port/skills/` as the skill root and injects
`omo-routing-adapter.md` at session start. Root `skills/` stay as the upstream
superpowers source; this directory contains the omo-aware adaptation.

The adaptation is two things:
1. **Curated role-based skills** — selected workflow skills are adapted to
   name roles (`context researcher`, `bounded implementer`, `per-task
   reviewer`, etc.) instead of hard-coding omo agent names.
2. **Plugin-injected omo adapter** — `omo-routing-adapter.md` is the canonical
   role-to-agent map: bounded implementer -> `@fixer`, frontend implementer ->
   `@designer`, per-task reviewer -> `@reviewer`, holistic reviewer ->
   `@oracle`, high-stakes advisor -> `@council`.

## How Skills Are Delivered

Skills ship via the superpowers opencode plugin, added to **both** plugin arrays
in `~/.config/opencode/`:

```json
// opencode.json AND tui.json
"plugin": [ ..., "superpowers@git+https://github.com/JinBa1/superpowers.git#main" ]
```

The plugin (`.opencode/plugins/superpowers.js` in the superpowers repo):
- `config` hook -> pushes `opencode-port/skills/` onto `config.skills.paths`
  when this curated tree exists, falling back to root `skills/` only for
  non-curated package layouts;
- `experimental.chat.messages.transform` hook → injects `using-superpowers`
  plus `omo-routing-adapter.md` into the first user message each session.

For testing this feature branch before merge, point the plugin URL at
`#feat/omo-slim-superpowers-gates` after pushing the branch. After merge, use
`#main`.

## This Dir

- **`skills/`** -> curated skill tree registered by the plugin.
- **`omo-routing-adapter.md`** -> canonical role-to-agent mapping and delegation thresholds.
- **`oh-my-opencode-slim/`** → `~/.config/opencode/oh-my-opencode-slim/` (omo file-based prompt overrides)
  - `orchestrator_append.md` — reinforces that the injected routing adapter is
    the source of truth and that superpowers gates are mandatory.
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
superpowers" should list the curated skills.

## Notes

- **v0 = prose-only gate enforcement, no enforcement hooks.** The plugin's hooks
  load skills and inject the bootstrap/adapter; review and verification gates
  are still prose. v1 may add mechanical enforcement, scoped by what v0 leaks.
- **Reviewer model must differ from the implementer** (fixer). Default:
  `openai/gpt-5.4-mini` reviewer vs `kimi-for-coding` fixer.
- **Reviewer read-only is prompt-enforced** in v0 (the prompt forbids writes;
  a probe confirmed read-only behavior) — not a hard config tool-gate. Hard
  tool-gating is a v1 item (omo custom-agent config exposes no `tools` field).
- Secrets live only in the user's live `oh-my-opencode-slim.json`, never here —
  this dir stores only the `agents` snippet, not the full config.
