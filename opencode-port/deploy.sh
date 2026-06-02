#!/usr/bin/env bash
# Deploy the client-side opencode-port into ~/.config/opencode/.
#
# Skills are NOT copied here — the superpowers opencode plugin registers this
# repo's curated opencode-port/skills tree. This script only deploys the
# omo-slim prompt overrides; the plugin entry + agents snippet are one-time
# manual edits (printed as reminders).
set -euo pipefail

SRC="$(cd "$(dirname "$0")" && pwd)"
DEST="$HOME/.config/opencode"

echo "Deploying prompt overrides -> $DEST/oh-my-opencode-slim/"
mkdir -p "$DEST/oh-my-opencode-slim"
cp "$SRC"/oh-my-opencode-slim/*.md "$DEST/oh-my-opencode-slim/"

PLUGIN='superpowers@git+https://github.com/JinBa1/superpowers.git#main'

cat <<EOF

One-time manual steps (deploy.sh does not edit JSON configs):

1. Add the superpowers plugin to BOTH plugin arrays:
     $DEST/opencode.json   -> "plugin": [ ..., "$PLUGIN" ]
     $DEST/tui.json        -> "plugin": [ ..., "$PLUGIN" ]
   (tui.json keeps its own plugin array; if you only edit opencode.json the
   TUI will not load the plugin — same gotcha as the omo version pin.)
   This registers the curated opencode-port/skills tree (config.skills.paths)
   and auto-injects 'using-superpowers' plus the omo routing adapter into the
   first user message each session. Do NOT also file-copy the skills into
   $DEST/skills/ — that would duplicate the plugin-registered set.

2. Merge the 'agents' block from
     $SRC/agents.snippet.json
   into
     $DEST/oh-my-opencode-slim.json
   (adds the custom 'reviewer' agent: openai/gpt-5.4-mini, prompt-enforced
   read-only, on a different model from the fixer/implementer).

Then restart opencode and verify:
  bunx oh-my-opencode-slim@beta doctor      # omo config OK
  (in opencode) "Tell me about your superpowers"   # plugin loaded + skills listed
EOF
