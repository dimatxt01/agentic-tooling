#!/usr/bin/env bash
# Tests for the critical-paths hook: same JSON Claude Code sends.
set -u
HOOK="$(cd "$(dirname "$0")/.." && pwd)/claude/hooks/critical-paths.sh"
REPO="$(mktemp -d)"; mkdir -p "$REPO/.claude"
printf '# test\nsrc/payments/*\ninfra/*   # deploy\n' > "$REPO/.claude/critical-paths"
pass=0; fail=0
check() { # expect(ask|allow) json
  out="$(printf '%s' "$2" | CLAUDE_PROJECT_DIR="$REPO" "$HOOK")"
  got=allow; [[ "$out" == *'"permissionDecision":"ask"'* ]] && got=ask
  if [ "$got" = "$1" ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL ($got != $1): $2"; fi
}
j() { node -e 'const [t,k,v]=process.argv.slice(1);console.log(JSON.stringify({tool_name:t,tool_input:{[k]:v}}))' "$@"; }
check ask   "$(j Edit file_path "$REPO/src/payments/ach.ts")"
check ask   "$(j Write file_path "$REPO/src/payments/settlement/engine.ts")"
check ask   "$(j Edit file_path "$REPO/infra/prod.tf")"
check allow "$(j Edit file_path "$REPO/src/webhooks/handler.ts")"
check allow "$(j Read file_path "$REPO/src/payments/ach.ts")"
check ask   "$(j Bash command "sed -i s/a/b/ src/payments/ach.ts")"
check allow "$(j Bash command "cat src/payments/ach.ts")"
check allow "$(j Bash command "npm test")"
echo "$pass passed, $fail failed"; [ "$fail" = 0 ]
