#!/usr/bin/env bash
# Personal setup: links the working agreement, orchestrator, roles, commands and skills into ~/.claude.
# Safe to re-run. Backs up anything it replaces. Because these are links, `git pull` keeps you current.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
ok()   { printf "  \033[32m✓\033[0m %s\n" "$1"; }
warn() { printf "  \033[33m!\033[0m %s\n" "$1"; }

echo "Checking tools"
for t in git node claude; do command -v "$t" >/dev/null && ok "$t" || warn "$t not found"; done
command -v gh >/dev/null && ok "gh (for /ship)" || warn "gh not found: brew install gh (needed for /ship)"
need=22.18.0; have="$(node -v 2>/dev/null | tr -d v || echo 0)"
[ "$(printf '%s\n%s\n' "$need" "$have" | sort -V | head -1)" = "$need" ] || warn "node $have < $need"

echo "Linking into ~/.claude"
mkdir -p "$HOME/.claude/agents" "$HOME/.claude/commands" "$HOME/.claude/skills"
link() { # src dest
  if [ -e "$2" ] && [ ! -L "$2" ]; then mv "$2" "$2.bak.$(date +%s)"; warn "backed up $2"; fi
  ln -sfn "$1" "$2"
}
link "$ROOT/claude/working-agreement.md" "$HOME/.claude/CLAUDE.md"
link "$ROOT/claude/orchestrator.md" "$HOME/.claude/orchestrator.md"
for f in "$ROOT"/claude/agents/*.md;   do link "$f" "$HOME/.claude/agents/$(basename "$f")"; done
for f in "$ROOT"/claude/commands/*.md; do link "$f" "$HOME/.claude/commands/$(basename "$f")"; done
for d in "$ROOT"/claude/skills/*/;     do link "${d%/}" "$HOME/.claude/skills/$(basename "$d")"; done
ok "working agreement, orchestrator, $(ls "$ROOT/claude/agents" | wc -l | tr -d ' ') roles, $(ls "$ROOT/claude/commands" | wc -l | tr -d ' ') commands, $(ls "$ROOT/claude/skills" | wc -l | tr -d ' ') skills"
case ":$PATH:" in *":$ROOT/bin:"*) ok "agentic is on your PATH" ;;
  *) warn "add to ~/.zshrc:  export PATH=\"$ROOT/bin:\$PATH\"   (then: source ~/.zshrc)" ;; esac
echo "Done. Next: agentic init <repo>"
