#!/usr/bin/env bash
# Deploy opencode-port/ into ~/.config/opencode/ for the v0 gated workflow.
set -euo pipefail

SRC="$(cd "$(dirname "$0")" && pwd)"
DEST="$HOME/.config/opencode"

echo "Deploying skills -> $DEST/skills/"
mkdir -p "$DEST/skills"
cp -r "$SRC"/skills/* "$DEST/skills/"

echo "Deploying prompt overrides -> $DEST/oh-my-opencode-slim/"
mkdir -p "$DEST/oh-my-opencode-slim"
cp "$SRC"/oh-my-opencode-slim/*.md "$DEST/oh-my-opencode-slim/"

echo
echo "One-time: merge the 'agents' block from"
echo "  $SRC/agents.snippet.json"
echo "into"
echo "  $DEST/oh-my-opencode-slim.json"
echo "(adds the custom 'reviewer' agent: openai/gpt-5.4-mini, prompt-enforced read-only)."
echo
echo "Then restart opencode and run:  bunx oh-my-opencode-slim@beta doctor"
