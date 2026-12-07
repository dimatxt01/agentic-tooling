#!/usr/bin/env bash
# One command to set up my agent workstation on a Mac.
# Safe to re-run: it checks before installing and never overwrites existing config without a backup.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
ok()   { printf "  \033[32m✓\033[0m %s\n" "$1"; }
warn() { printf "  \033[33m!\033[0m %s\n" "$1"; }
step() { printf "\n\033[1m%s\033[0m\n" "$1"; }

step "1. Tools"
command -v brew >/dev/null || { warn "Homebrew missing: https://brew.sh"; exit 1; }
for tool in git gh; do
  command -v "$tool" >/dev/null && ok "$tool" || { brew install "$tool"; ok "$tool installed"; }
done
command -v herdr >/dev/null && ok "herdr $(herdr --version 2>/dev/null || true)" || { brew install herdr; ok "herdr installed"; }

step "2. Node >= 22.18"
need="22.18.0"
have="$(node -v 2>/dev/null | tr -d v || echo 0)"
if [ "$(printf '%s\n%s\n' "$need" "$have" | sort -V | head -1)" = "$need" ]; then ok "node $have"
else warn "node $have is too old: run 'brew install node@22' (or 'mise use -g node@22') and re-run"; fi

step "3. Agents"
command -v claude >/dev/null && ok "Claude Code $(claude --version 2>/dev/null | head -1)" \
  || warn "Claude Code missing: npm install -g @anthropic-ai/claude-code"
command -v grok >/dev/null && ok "Grok CLI" || warn "Grok CLI not on PATH (used as the second-opinion reviewer)"
herdr integration install claude >/dev/null 2>&1 && ok "herdr <-> Claude Code integration" \
  || warn "run 'herdr integration install claude' manually (check 'herdr integration status')"

step "4. Personal Claude Code config (~/.claude)"
mkdir -p "$HOME/.claude/agents" "$HOME/.claude/commands"
backup() { [ -e "$1" ] && [ ! -L "$1" ] && cp "$1" "$1.bak.$(date +%s)" && warn "backed up $1"; true; }
backup "$HOME/.claude/CLAUDE.md"
ln -sf "$ROOT/claude/global-instructions.md" "$HOME/.claude/CLAUDE.md" && ok "~/.claude/CLAUDE.md -> claude/global-instructions.md"
for f in "$ROOT"/claude/agents/*.md "$ROOT"/claude/commands/*.md; do
  dest="$HOME/.claude/$(basename "$(dirname "$f")")/$(basename "$f")"
  backup "$dest"; ln -sf "$f" "$dest"
done
ok "subagents: planner, implementer, reviewer, verifier, releaser"
ok "commands: /verify, /review"

step "5. Workspaces"
"$ROOT/bin/herd-up" --dry-run

printf "\nDone. Next:\n  bin/agents-init <repo>   add guardrails to a repo\n  bin/herd-up              open all projects in herdr\n  herdr                    attach\n"
