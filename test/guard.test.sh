#!/usr/bin/env bash
# Tests for the guard hook: feeds it the same JSON Claude Code sends.
set -u
GUARD="$(cd "$(dirname "$0")/.." && pwd)/claude/hooks/guard.sh"
pass=0; fail=0
check() { # expected-exit command
  local json; json=$(node -e 'console.log(JSON.stringify({tool_name:"Bash",tool_input:{command:process.argv[1]}}))' "$2")
  printf '%s' "$json" | "$GUARD" 2>/dev/null; local got=$?
  if [ "$got" = "$1" ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL ($got != $1): $2"; fi
}
check 2 "git push origin main"
check 2 "git push --force origin feat/x"
check 2 "git push -f"
check 2 "rm -rf ~"
check 2 "cat .env"
check 0 "git push origin feat/retry-backoff"
check 0 "git push -u origin fix/main-menu"
check 0 "npm test"
check 0 "rm -rf node_modules"
echo "$pass passed, $fail failed"; [ "$fail" = 0 ]
