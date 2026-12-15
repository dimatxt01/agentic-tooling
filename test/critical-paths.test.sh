#!/usr/bin/env bash
# Tests for the critical-paths hook: same JSON Claude Code sends.
set -u
HOOK="$(cd "$(dirname "$0")/.." && pwd)/claude/hooks/critical-paths.sh"
REPO="$(mktemp -d)"; mkdir -p "$REPO/.claude"
printf '# test\nsrc/payments/*\ninfra/*   # deploy\n**/PayCard.tsx\n' > "$REPO/.claude/critical-paths"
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
# globs like **/X match X at any depth, and only X
check ask   "$(j Edit file_path "$REPO/src/components/PayCard.tsx")"
check ask   "$(j Write file_path "$REPO/PayCard.tsx")"
check ask   "$(j NotebookEdit notebook_path "$REPO/infra/run.ipynb")"
check ask   "$(j MultiEdit file_path "$REPO/src/payments/ach.ts")"
check allow "$(j Edit file_path "$REPO/src/components/OldPayCard.tsx")"
# Bash: ask only when the command writes to a critical path
check allow "$(j Bash command "npm run check > /tmp/x.log 2>&1")"
check allow "$(j Bash command "npm run build 2>&1 | tail -5")"
check allow "$(j Bash command "node scripts/gen.js > /dev/null")"
check allow "$(j Bash command "echo hi > out.log")"
check allow "$(j Bash command "cat src/components/PayCard.tsx")"
check allow "$(j Bash command "ls src/payments")"
check allow "$(j Bash command "grep -rn amount src/payments")"
check allow "$(j Bash command "find . -name PayCard.tsx")"
check allow "$(j Bash command "git status")"
check allow "$(j Bash command "git diff src/payments/ach.ts")"
check allow "$(j Bash command "git log -- infra/prod.tf")"
check allow "$(j Bash command "cp src/payments/ach.ts /tmp/ach.bak")"
check allow "$(j Bash command "rm -rf node_modules")"
check ask   "$(j Bash command "echo x > src/payments/ach.ts")"
check ask   "$(j Bash command "echo x >> infra/prod.tf")"
check ask   "$(j Bash command "echo x > $REPO/src/components/PayCard.tsx")"
check ask   "$(j Bash command "rm src/components/PayCard.tsx")"
check ask   "$(j Bash command "rm -f infra/prod.tf")"
check ask   "$(j Bash command "mv src/payments/ach.ts src/old.ts")"
check ask   "$(j Bash command "cp /tmp/x.ts src/payments/ach.ts")"
check ask   "$(j Bash command "npm test | tee infra/log.txt")"
check ask   "$(j Bash command "sed -i '' 's/a/b/' src/components/PayCard.tsx")"
check ask   "$(j Bash command "truncate -s 0 infra/prod.tf")"
check ask   "$(j Bash command "git checkout -- src/payments/ach.ts")"
check ask   "$(j Bash command "git restore src/components/PayCard.tsx")"
check ask   "$(j Bash command "npm test && rm infra/prod.tf")"
echo "$pass passed, $fail failed"; [ "$fail" = 0 ]
