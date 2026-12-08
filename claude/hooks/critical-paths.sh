#!/usr/bin/env bash
# Claude Code PreToolUse hook: any edit to a CRITICAL path needs a human's explicit OK.
# Critical paths are declared per repo in .claude/critical-paths (one glob per line, # comments).
# Output "ask" -> Claude Code stops and asks the human; the agent can't approve itself.
input="$(cat)"
read_json() { printf '%s' "$input" | node -e 'let s="";process.stdin.on("data",d=>s+=d).on("end",()=>{try{const j=JSON.parse(s);const p=process.argv[1].split(".");let v=j;for(const k of p)v=v?.[k];process.stdout.write(v==null?"":String(v))}catch{}})' "$1"; }

root="${CLAUDE_PROJECT_DIR:-$PWD}"
list="$root/.claude/critical-paths"
[ -f "$list" ] || exit 0

tool="$(read_json tool_name)"
case "$tool" in
  Edit|Write|MultiEdit|NotebookEdit) targets="$(read_json tool_input.file_path)$(read_json tool_input.notebook_path)" ;;
  Bash) targets="$(read_json tool_input.command)" ;;
  *) exit 0 ;;
esac

ask() {
  node -e 'console.log(JSON.stringify({hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"ask",
    permissionDecisionReason:process.argv[1]}}))' "$1"
  exit 0
}

while IFS= read -r pattern || [ -n "$pattern" ]; do
  pattern="${pattern%%#*}"; pattern="$(echo "$pattern" | xargs)"; [ -z "$pattern" ] && continue
  if [ "$tool" = Bash ]; then
    # only commands that can write: redirects, sed -i, mv, cp, rm, tee, git checkout/restore of a file
    prefix="${pattern%%\**}"
    if [[ "$targets" == *"$prefix"* ]] && [[ "$targets" =~ (\>|sed[[:space:]]+-i|[[:space:]]mv[[:space:]]|[[:space:]]cp[[:space:]]|rm[[:space:]]|tee[[:space:]]|git[[:space:]]+(checkout|restore)) ]]; then
      ask "CRITICAL PATH ($pattern): this command may change a critical file. Human approval required. Agent: explain why this change is needed and what you verified."
    fi
  else
    rel="${targets#"$root"/}"
    # shellcheck disable=SC2053
    if [[ "$rel" == $pattern ]]; then
      ask "CRITICAL PATH ($pattern): $rel is on the critical path. Human approval required. Agent: before applying, explain the change, the risk, and how it will be verified."
    fi
  fi
done < "$list"
exit 0
