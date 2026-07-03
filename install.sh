#!/usr/bin/env bash
# Installs the frugal-orchestrator skill and its worker agents into ~/.claude.
set -euo pipefail

SRC="$(cd "$(dirname "$0")" && pwd)"
SKILL_DIR="$HOME/.claude/skills/frugal-orchestrator"
AGENTS_DIR="$HOME/.claude/agents"

mkdir -p "$SKILL_DIR" "$AGENTS_DIR"
cp "$SRC/skill/SKILL.md" "$SKILL_DIR/SKILL.md"

for f in "$SRC"/agents/*.md; do
  name="$(basename "$f")"
  if [[ -e "$AGENTS_DIR/$name" ]] && ! cmp -s "$f" "$AGENTS_DIR/$name"; then
    echo "SKIP $name — a different file with this name already exists in $AGENTS_DIR"
    echo "     (diff it and merge manually if you customized it)"
    continue
  fi
  cp "$f" "$AGENTS_DIR/$name"
  echo "OK   $name"
done

echo
echo "Installed. Restart Claude Code (or open a new session) to pick it up."
echo "Note: make sure CLAUDE_CODE_SUBAGENT_MODEL is NOT set — it overrides per-agent models."
