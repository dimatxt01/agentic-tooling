#!/usr/bin/env bash
# Tests for the guard hook: feeds it the same JSON Claude Code sends, from a temp repo on a known branch.
set -u
GUARD="$(cd "$(dirname "$0")/.." && pwd)/claude/hooks/guard.sh"
R="$(mktemp -d)"; trap 'rm -rf "$R"' EXIT
git -C "$R" init -q; git -C "$R" -c user.email=t@t -c user.name=t commit -q --allow-empty -m init
on() { git -C "$R" checkout -q -B "$1"; }
pass=0; fail=0
check() { # expected-exit command
  local json; json=$(node -e 'console.log(JSON.stringify({tool_name:"Bash",tool_input:{command:process.argv[1]}}))' "$2")
  (cd "$R" && printf '%s' "$json" | "$GUARD" 2>/dev/null); local got=$?
  if [ "$got" = "$1" ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL ($got != $1) on $(git -C "$R" branch --show-current): $2"; fi
}
on feat/x
check 2 "git push origin main"
check 2 "git push --force origin feat/x"
check 2 "git push -f"
check 2 "rm -rf ~"
check 2 "cat .env"
check 0 "git push origin feat/retry-backoff"
check 0 "git push -u origin fix/main-menu"
check 0 "npm test"
check 0 "rm -rf node_modules"
# force push in other forms
check 2 "git push origin +main"
check 2 "git push origin +feat/x"
check 2 "git push origin +HEAD:feat/x"
check 2 "git push --mirror origin"
check 2 "git push -uf origin x"
check 2 "git push --force-with-lease origin feat/x"
check 0 "git push --follow-tags origin feat/x"
check 0 "git push origin feat/x && rm -rf dist"
# push to main in other forms
check 2 "git push origin HEAD:refs/heads/main"
check 2 "git push origin feat/x:main"
check 0 "git push"
check 0 "git push -u origin HEAD"
on main
check 2 "git push"
check 2 "git push -u origin HEAD"
check 2 "git push origin"
check 0 "git push origin feat/x"
on master
check 2 "git push"
on feat/x
# global options before push
check 2 "git -C . push origin main"
check 2 "git -c push.default=current push origin main"
check 2 "git --no-pager push --force origin feat/x"
check 2 "git -C . -c a=b push origin +feat/x"
check 0 "git -C . push origin feat/x"
check 0 "git -C . push"
check 0 "git -C . log -3 && git -C . status"
on main
check 2 "git -C . push"
check 2 "git -C . push -u origin HEAD"
check 2 "git push -o ci.skip origin"
check 2 "git push --push-option ci.skip origin"
check 2 "git push --repo origin"
check 0 "git push -o ci.skip origin feat/x"
D2="$(mktemp -d)"; git -C "$D2" init -q -b feat/y; git -C "$D2" -c user.email=t@t -c user.name=t commit -q --allow-empty -m init
check 0 "git -C $D2 push"
rm -rf "$D2"
on feat/x
# no target and a -C folder that can't be resolved: block and ask for an explicit branch
check 2 "git -C \"\$HOME/repo\" push"
check 2 "git -C '/tmp/x' push"
check 2 "git -C \$REPO push"
check 2 "git -C ~/code/app push -u origin HEAD"
check 2 "git -C /no/such/dir push"
check 0 "git -C \$REPO push origin feat/x"
check 0 "git -C ~/code/app push -u origin feat/x"
# secrets: only a .env file argument counts
check 2 "cat config/.env.local"
check 2 "grep KEY .env"
check 2 "cp .env /tmp/x"
check 0 "git log | head -3 && echo process.env.X"
check 0 "grep -rn process.env src"
echo "$pass passed, $fail failed"; [ "$fail" = 0 ]
