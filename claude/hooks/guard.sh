#!/usr/bin/env bash
# Claude Code PreToolUse hook for Bash. Exit 2 = block the command and tell the agent why.
# Enforced by the harness, not by the prompt: the agent can't talk its way past it.
# Local rules only: `agentic protect --apply` is what makes GitHub itself refuse direct pushes.
input="$(cat)"
cmd="$(printf '%s' "$input" | node -e 'let s="";process.stdin.on("data",d=>s+=d).on("end",()=>{try{process.stdout.write(JSON.parse(s).tool_input?.command??"")}catch{}})')"

block() { echo "BLOCKED by guard: $1" >&2; exit 2; }

# never push to main/master, never force-push (--force, -f in any short-flag group, +refspec, --mirror)
# global options may come first: git -C <dir> push, git -c key=val push, git --no-pager push
gopt='[[:space:]]+(-[Cc][[:space:]]*[^[:space:]]+|--[a-zA-Z-]+(=[^[:space:]]*)?)'
if [[ "$cmd" =~ git(($gopt)*)[[:space:]]+push([^\;\&\|]*) ]]; then
  opts="${BASH_REMATCH[1]}"; push=" ${BASH_REMATCH[${#BASH_REMATCH[@]}-1]} "
  dir=.; [[ "$opts" =~ -C[[:space:]]*([^[:space:]]+) ]] && dir="${BASH_REMATCH[1]}"
  [[ "$push" =~ (--force|--mirror|[[:space:]]-[a-zA-Z]*f[a-zA-Z]*[[:space:]]|[[:space:]:]\+) ]] && block "force push. Open a PR instead."
  [[ "$push" =~ ([[:space:]:]|refs/heads/)(main|master)[[:space:]] ]] && block "push to main. Push a branch and open a PR."
  # no target branch named (bare push, or HEAD): it pushes the current branch
  args=(); skip=0
  for w in $push; do
    if [ "$skip" = 1 ]; then skip=0; continue; fi
    case "$w" in -o|--push-option|--repo) skip=1 ;; -*) ;; *) args+=("$w") ;; esac
  done
  if [ "${#args[@]}" -lt 2 ] || [[ " ${args[*]} " == *" HEAD "* ]]; then
    # a quoted, variable or ~ path can't be resolved here: fail closed, not open
    cur=""; [[ "$dir" =~ [\"\'\$\`~] ]] || cur="$(git -C "$dir" rev-parse --abbrev-ref HEAD 2>/dev/null)"
    [ -n "$cur" ] || block "can't tell which branch this pushes. Name it: git push origin <branch>."
    [[ "$cur" == main || "$cur" == master ]] && block "push from $cur. Push a branch and open a PR."
  fi
fi
# destructive deletes outside the repo
[[ "$cmd" =~ rm[[:space:]]+-[a-zA-Z]*r[a-zA-Z]*f?[[:space:]]+(/|~|\$HOME)([[:space:]]|$) ]] && block "recursive delete of / or home."
# secrets: a reader command with a .env file as an argument (not process.env in other text)
if [[ "$cmd" =~ (^|[\;\&\|[:space:]])(cat|less|head|tail|grep|cp)[[:space:]] ]] &&
   [[ "$cmd" =~ (^|[[:space:]/\'\"=])\.env([.[:space:]\'\"]|$) ]]; then
  block "reading .env. Ask the human for the value you need."
fi
exit 0
