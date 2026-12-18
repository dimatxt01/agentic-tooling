#!/usr/bin/env bash
# agentic init adds check.sh, the Stop hook, the verify skill and REVIEW.md; agentic update brings them into an
# existing repo, keeps every repo-owned file as it is, and syncs the managed hook.
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
R="$(mktemp -d)"; T="$(mktemp -d)"; trap 'rm -rf "$R" "$T"' EXIT
pass=0; fail=0
ok() { if [ "$1" = 0 ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL: $2"; fi; }
stops() { node -e 'const s=require(process.argv[1]);console.log((s.hooks?.Stop??[]).filter(e=>JSON.stringify(e).includes("agentic-on-stop.sh")).length)' "$R/.claude/settings.json"; }

# an existing repo from before this release: own settings, no check.sh, no Stop hook
mkdir -p "$R/.claude/hooks"; printf '#!/bin/sh\necho mine\n' > "$R/.claude/hooks/on-stop.sh"; cp "$R/.claude/hooks/on-stop.sh" "$T/own-hook"
printf '{"permissions":{"allow":["Bash(make test)"]},"hooks":{"PreToolUse":[],"Stop":[{"hooks":[{"type":"command","command":".claude/hooks/on-stop.sh"}]}]}}\n' > "$R/.claude/settings.json"
printf 'module x\n' > "$R/go.mod"
"$ROOT/bin/agentic" update "$R" >/dev/null; ok $? "update failed"
[ -x "$R/scripts/check.sh" ] && grep -q "go test ./..." "$R/scripts/check.sh"; ok $? "check.sh missing, not executable or not from the detected stack"
[ -x "$R/.claude/hooks/agentic-on-stop.sh" ] && cmp -s "$ROOT/claude/hooks/agentic-on-stop.sh" "$R/.claude/hooks/agentic-on-stop.sh"; ok $? "agentic-on-stop.sh not installed"
[ "$(stops)" = 1 ]; ok $? "Stop hook not wired exactly once"
node -e 'const s=require(process.argv[1]);const ours=s.hooks.Stop.find(e=>JSON.stringify(e).includes("agentic-on-stop.sh"));process.exit(ours.hooks[0].timeout>0&&s.permissions.allow.includes("Bash(make test)")?0:1)' "$R/.claude/settings.json"; ok $? "no timeout on the Stop hook, or repo rule dropped"
cmp -s "$R/.claude/hooks/on-stop.sh" "$T/own-hook"; ok $? "update overwrote the repo's own .claude/hooks/on-stop.sh"
node -e 'const s=require(process.argv[1]);process.exit(s.hooks.Stop.some(e=>JSON.stringify(e).includes("\".claude/hooks/on-stop.sh\""))?0:1)' "$R/.claude/settings.json"; ok $? "update dropped the repo's own Stop hook entry"
cmp -s "$ROOT/templates/skills/verify/SKILL.md" "$R/.claude/skills/verify/SKILL.md"; ok $? "verify skill not installed"
cmp -s "$ROOT/templates/REVIEW.md" "$R/REVIEW.md"; ok $? "REVIEW.md not installed"
grep -q '^/REVIEW.md' "$R/.github/CODEOWNERS"; ok $? "REVIEW.md not in CODEOWNERS"
grep -q '^- `scripts/check.sh`: typecheck' "$R/AGENTS.md"; ok $? "AGENTS.md does not list scripts/check.sh"

# the repo edits its own files; a second update keeps them and does not double the hook
echo "# mine" >> "$R/scripts/check.sh"; echo "# mine" >> "$R/REVIEW.md"; echo "# mine" >> "$R/.claude/skills/verify/SKILL.md"
for f in scripts/check.sh REVIEW.md .claude/skills/verify/SKILL.md; do cp "$R/$f" "$R/$f.want"; done
echo "# stale" >> "$R/.claude/hooks/agentic-on-stop.sh"
"$ROOT/bin/agentic" update "$R" >/dev/null
for f in scripts/check.sh REVIEW.md .claude/skills/verify/SKILL.md; do cmp -s "$R/$f" "$R/$f.want"; ok $? "update overwrote $f"; done
cmp -s "$ROOT/claude/hooks/agentic-on-stop.sh" "$R/.claude/hooks/agentic-on-stop.sh"; ok $? "update did not sync the managed agentic-on-stop.sh"
[ "$(stops)" = 1 ]; ok $? "second update doubled the Stop hook"
echo "$pass passed, $fail failed"; [ "$fail" = 0 ]
