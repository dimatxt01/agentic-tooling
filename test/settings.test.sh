#!/usr/bin/env bash
# The repo settings template denies what can't be undone, keeps allow rules narrow, and merges into an
# existing .claude/settings.json without losing the repo's own rules.
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; TPL="$ROOT/templates/settings.json"
pass=0; fail=0
ok() { if [ "$1" = 0 ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL: $2"; fi; }
has() { node -e 'const s=require(process.argv[1]);process.exit((s.permissions[process.argv[2]]??[]).includes(process.argv[3])?0:1)' "$1" "$2" "$3"; }
for rule in 'Read(.env)' 'Read(.env.*)' 'Read(**/secrets/**)' \
  'Bash(git reset --hard*)' 'Bash(git clean *)' 'Bash(git checkout -- *)' 'Bash(git restore *)' 'Bash(git stash drop*)' \
  'Bash(gh pr merge*)' 'Bash(git push --force*)' 'Bash(git push -f*)' 'Bash(npm publish*)' \
  'Bash(git push *+*)' 'Bash(git push *--mirror*)' \
  'Bash(gh api *-X PUT*merge*)' 'Bash(gh api *merge*-X PUT*)' 'Bash(gh api *--method PUT*merge*)' 'Bash(gh api *merge*--method PUT*)' \
  'Edit(/.claude/hooks/**)' 'Edit(/.claude/settings*.json)' 'Edit(/scripts/check.sh)' 'Edit(/tests/acceptance/**)'; do
  has "$TPL" deny "$rule"; ok $? "deny missing $rule"
done
node -e 'const a=require(process.argv[1]).permissions.allow;process.exit(a.some(r=>/^Bash\((\*|git push|git \*|gh \*)/.test(r))?1:0)' "$TPL"
ok $? "allow has a broad rule (Bash(*), git push, git *, gh *)"
has "$TPL" deny 'Bash(gh api *merge*)'; [ $? = 1 ]; ok $? "gh api deny also blocks reads like --jq .mergeable"

node -e 'const s=require(process.argv[1]);const h=s.hooks.Stop[0].hooks[0];process.exit(h.command.includes("agentic-on-stop.sh")&&h.timeout>0?0:1)' "$TPL"
ok $? "Stop hook missing or without a timeout"

# merge keeps the repo's own rules and is idempotent
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
printf '{"permissions":{"allow":["Bash(make test)"],"deny":["Read(./config/prod.key)"]},"model":"x"}\n' > "$T/s.json"
node "$ROOT/bin/lib-merge-settings.mjs" "$T/s.json" "$TPL" >/dev/null
has "$T/s.json" allow 'Bash(make test)'; ok $? "merge dropped the repo's allow rule"
has "$T/s.json" deny 'Read(./config/prod.key)'; ok $? "merge dropped the repo's deny rule"
has "$T/s.json" deny 'Bash(git clean *)'; ok $? "merge did not add template deny rules"
node -e 'process.exit(require(process.argv[1]).model==="x"?0:1)' "$T/s.json"; ok $? "merge dropped an unrelated key"
cp "$T/s.json" "$T/once.json"; node "$ROOT/bin/lib-merge-settings.mjs" "$T/s.json" "$TPL" >/dev/null
cmp -s "$T/s.json" "$T/once.json"; ok $? "second merge changed the file"
echo "$pass passed, $fail failed"; [ "$fail" = 0 ]
