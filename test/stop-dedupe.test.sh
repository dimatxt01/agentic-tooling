#!/usr/bin/env bash
# A repo that already has a Stop hook running scripts/check.sh must not get a second one from init or update.
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
D="$(mktemp -d)"; trap 'rm -rf "$D"' EXIT
pass=0; fail=0
ok() { if [ "$1" = 0 ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL: $2"; fi; }
ours() { node -e 'const s=require(process.argv[1]);console.log((s.hooks?.Stop??[]).filter(e=>JSON.stringify(e).includes("agentic-on-stop.sh")).length)' "$1/.claude/settings.json"; }
total() { node -e 'const s=require(process.argv[1]);console.log((s.hooks?.Stop??[]).length)' "$1/.claude/settings.json"; }

mkrepo() {
  local r="$D/$1"; mkdir -p "$r/.claude/hooks" "$r/scripts"
  printf '#!/bin/sh\nexec bash scripts/check.sh\n' > "$r/.claude/hooks/on-stop.sh"
  printf '#!/bin/sh\ntrue\n' > "$r/scripts/check.sh"
  printf '{"hooks":{"Stop":[%s]}}\n' "$2" > "$r/.claude/settings.json"
  printf 'module x\n' > "$r/go.mod"
  echo "$r"
}

for cmd in update init; do
  R="$(mkrepo "script-$cmd" '{"hooks":[{"type":"command","command":"\"$CLAUDE_PROJECT_DIR\"/.claude/hooks/on-stop.sh"}]}')"
  cp "$R/.claude/hooks/on-stop.sh" "$D/own-hook"
  out="$("$ROOT/bin/agentic" $cmd "$R")"; ok $? "$cmd failed"
  [ ! -e "$R/.claude/hooks/agentic-on-stop.sh" ]; ok $? "$cmd installed agentic-on-stop.sh next to a Stop hook that runs check.sh"
  [ "$(ours "$R")" = 0 ] && [ "$(total "$R")" = 1 ]; ok $? "$cmd added a second Stop entry"
  cmp -s "$R/.claude/hooks/on-stop.sh" "$D/own-hook"; ok $? "$cmd changed the repo's own on-stop.sh"
  echo "$out" | grep -qi 'skip.*agentic-on-stop.sh' && echo "$out" | grep -q 'already runs scripts/check.sh'; ok $? "$cmd output does not say it skipped and why: $out"
done

R="$(mkrepo inline '{"hooks":[{"type":"command","command":"bash scripts/check.sh"}]}')"
"$ROOT/bin/agentic" update "$R" >/dev/null
[ ! -e "$R/.claude/hooks/agentic-on-stop.sh" ] && [ "$(ours "$R")" = 0 ] && [ "$(total "$R")" = 1 ]; ok $? "inline check.sh Stop command not detected"

R="$(mkrepo other '{"hooks":[{"type":"command","command":"\"$CLAUDE_PROJECT_DIR\"/.claude/hooks/on-stop.sh"}]}')"
printf '#!/bin/sh\necho mine\n' > "$R/.claude/hooks/on-stop.sh"
"$ROOT/bin/agentic" update "$R" >/dev/null
[ -x "$R/.claude/hooks/agentic-on-stop.sh" ] && [ "$(ours "$R")" = 1 ]; ok $? "a Stop hook that does not run check.sh must not suppress ours"

R="$(mkrepo health '{"hooks":[{"type":"command","command":"bash scripts/healthcheck.sh"}]}')"
"$ROOT/bin/agentic" update "$R" >/dev/null
[ -x "$R/.claude/hooks/agentic-on-stop.sh" ] && [ "$(ours "$R")" = 1 ]; ok $? "a Stop command running scripts/healthcheck.sh must not suppress ours"

R="$(mkrepo comment '{"hooks":[{"type":"command","command":"\"$CLAUDE_PROJECT_DIR\"/.claude/hooks/on-stop.sh"}]}')"
printf '#!/bin/sh\n# TODO: maybe run scripts/check.sh\necho mine\n' > "$R/.claude/hooks/on-stop.sh"
"$ROOT/bin/agentic" update "$R" >/dev/null
[ -x "$R/.claude/hooks/agentic-on-stop.sh" ] && [ "$(ours "$R")" = 1 ]; ok $? "a comment mentioning scripts/check.sh must not suppress ours"

for c in '\"$CLAUDE_PROJECT_DIR\"/scripts/check.sh' './scripts/check.sh --fast' 'npm ci \u0026\u0026 bash scripts/check.sh'; do
  R="$(mkrepo "cmd-$RANDOM" "{\"hooks\":[{\"type\":\"command\",\"command\":\"$c\"}]}")"
  "$ROOT/bin/agentic" update "$R" >/dev/null
  [ ! -e "$R/.claude/hooks/agentic-on-stop.sh" ] && [ "$(ours "$R")" = 0 ]; ok $? "Stop command '$c' not detected as running scripts/check.sh"
done

R="$(mkrepo prior '{"hooks":[{"type":"command","command":"\"$CLAUDE_PROJECT_DIR\"/.claude/hooks/on-stop.sh"}]},{"hooks":[{"type":"command","command":"\"$CLAUDE_PROJECT_DIR\"/.claude/hooks/agentic-on-stop.sh","timeout":300}]}')"
cp "$R/.claude/settings.json" "$D/prior-settings"; cp "$ROOT/claude/hooks/agentic-on-stop.sh" "$R/.claude/hooks/agentic-on-stop.sh"; echo "# mine" >> "$R/.claude/hooks/agentic-on-stop.sh"
cp "$R/.claude/hooks/agentic-on-stop.sh" "$D/prior-hook"
out="$("$ROOT/bin/agentic" update "$R")"; ok $? "update failed on a repo with a prior duplicate"
echo "$out" | grep -qi 'duplicate' && echo "$out" | grep -q 'agentic-on-stop.sh'; ok $? "prior duplicate not reported: $out"
[ "$(total "$R")" = 2 ] && [ "$(ours "$R")" = 1 ] && [ -e "$R/.claude/hooks/agentic-on-stop.sh" ]; ok $? "update deleted the prior duplicate"
cmp -s "$R/.claude/hooks/agentic-on-stop.sh" "$D/prior-hook"; ok $? "update rewrote the prior duplicate's file"

echo "$pass passed, $fail failed"; [ "$fail" = 0 ]
