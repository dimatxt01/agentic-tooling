#!/usr/bin/env bash
# agentic init must copy every tracked file of each skill (references/, scripts/), not just SKILL.md,
# and must not copy untracked junk from the skills folder.
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
REPO="$(mktemp -d)"; JUNK="$ROOT/claude/skills/.agentic-test-junk"
trap 'rm -rf "$REPO" "$JUNK"' EXIT
touch "$JUNK"
"$ROOT/bin/agentic" init "$REPO" >/dev/null || { echo "init: agentic init failed"; exit 1; }
fail=0
while IFS= read -r f; do
  rel="${f#claude/skills/}"
  cmp -s "$ROOT/$f" "$REPO/.claude/skills/$rel" || { echo "  missing or different: .claude/skills/$rel"; fail=1; }
done < <(git -C "$ROOT" ls-files -- claude/skills)
[ -e "$REPO/.claude/skills/.agentic-test-junk" ] && { echo "  copied untracked file"; fail=1; }
[ $fail = 0 ] && echo "init OK: tracked skill files copied, untracked skipped" || { echo "init FAILED"; exit 1; }
