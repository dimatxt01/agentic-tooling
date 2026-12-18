#!/usr/bin/env bash
# Stop hook: exit 2 with the failure output while scripts/check.sh fails, exit 0 with a systemMessage on the
# third failure in a row, exit 0 when it passes, skip when check.sh is missing or nothing changed since a pass.
set -u
HOOK="$(cd "$(dirname "$0")/.." && pwd)/claude/hooks/agentic-on-stop.sh"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
export TMPDIR="$T/tmp"; mkdir -p "$TMPDIR"
R="$T/repo"; mkdir -p "$R/scripts"; git -C "$R" init -q
printf '#!/usr/bin/env bash\necho run >> "%s/runs"\nfor i in $(seq 1 100); do echo "line $i"; done\n[ -f "%s/ok" ]\n' "$T" "$R" > "$R/scripts/check.sh"
git -C "$R" add -A; git -C "$R" -c user.email=t@t -c user.name=t commit -qm init
pass=0; fail=0
ok() { if [ "$1" = 0 ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL: $2"; fi; }
stop() { CLAUDE_PROJECT_DIR="$R" bash "$HOOK" < /dev/null > "$T/out" 2> "$T/err"; }
runs() { wc -l < "$T/runs" | tr -d ' '; }

stop; [ $? = 2 ]; ok $? "1st failure should exit 2"
grep -q "line 100" "$T/err" && ! grep -q "line 20$" "$T/err"; ok $? "stderr should hold the last 80 lines only"
grep -q "Say what's blocking you" "$T/err"; ok $? "no blocking-instruction line"
grep -q "Checks failed" "$T/out"; ok $? "stdout should not be empty"
stop; [ $? = 2 ]; ok $? "2nd failure should exit 2"
stop; [ $? = 0 ]; ok $? "3rd failure should let the agent stop"
grep -q '"systemMessage"' "$T/out"; ok $? "3rd failure needs a systemMessage"
# a red baseline it gave up on: skip while the tree is unchanged, check again once it changes
n="$(runs)"; stop; [ $? = 0 ] && [ "$(runs)" = "$n" ]; ok $? "unchanged tree after giving up should skip, not rerun"
stop; [ $? = 0 ] && [ "$(runs)" = "$n" ]; ok $? "later unchanged turns should keep skipping"
echo z > "$R/wip.txt"; stop; [ $? = 2 ] && [ "$(runs)" -gt "$n" ]; ok $? "a change after giving up should run the checks again"
rm "$R/wip.txt"
AGENTIC_STOP_CHECKS=0 CLAUDE_PROJECT_DIR="$R" bash "$HOOK" < /dev/null >/dev/null 2>&1; [ $? = 0 ]; ok $? "AGENTIC_STOP_CHECKS=0 should skip"
n="$(runs)"; AGENTIC_STOP_CHECKS=0 CLAUDE_PROJECT_DIR="$R" bash "$HOOK" < /dev/null >/dev/null 2>&1; [ "$(runs)" = "$n" ]; ok $? "AGENTIC_STOP_CHECKS=0 should not run the checks"

touch "$R/ok"; stop; [ $? = 0 ]; ok $? "passing checks should exit 0"
n="$(runs)"; stop; [ $? = 0 ] && [ "$(runs)" = "$n" ]; ok $? "nothing changed since a pass: should skip"
echo x > "$R/new.txt"; stop; [ "$(runs)" -gt "$n" ]; ok $? "an untracked file change should rerun the checks"
n="$(runs)"; echo y > "$R/new.txt"; stop; [ "$(runs)" -gt "$n" ]; ok $? "editing an untracked file should rerun the checks"
rm "$R/ok"; stop; [ $? = 2 ]; ok $? "a failure after a pass should exit 2"

rm "$R/scripts/check.sh"; stop; [ $? = 0 ]; ok $? "missing scripts/check.sh should skip with 0"
echo "$pass passed, $fail failed"; [ "$fail" = 0 ]
