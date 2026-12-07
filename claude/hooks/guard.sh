#!/usr/bin/env bash
# Claude Code PreToolUse hook for Bash. Exit 2 = block the command and tell the agent why.
# Enforced by the harness, not by the prompt: the agent can't talk its way past it.
input="$(cat)"
cmd="$(printf '%s' "$input" | node -e 'let s="";process.stdin.on("data",d=>s+=d).on("end",()=>{try{process.stdout.write(JSON.parse(s).tool_input?.command??"")}catch{}})')"

block() { echo "BLOCKED by guard: $1" >&2; exit 2; }

# never push straight to main/master, never force-push
if [[ "$cmd" =~ git[[:space:]]+push ]]; then
  [[ "$cmd" =~ (--force|[[:space:]]-f([[:space:]]|$)) ]] && block "force push. Open a PR instead."
  [[ "$cmd" =~ (^|[[:space:]:])(main|master)([[:space:]]|$) ]] && block "push to main. Push a branch and open a PR."
fi
# destructive deletes outside the repo
[[ "$cmd" =~ rm[[:space:]]+-[a-zA-Z]*r[a-zA-Z]*f?[[:space:]]+(/|~|\$HOME)([[:space:]]|$) ]] && block "recursive delete of / or home."
# secrets
[[ "$cmd" =~ (cat|less|head|tail|grep|cp)[[:space:]].*\.env ]] && block "reading .env. Ask the human for the value you need."
exit 0
