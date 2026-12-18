#!/usr/bin/env bash
# Claude Code PreToolUse hook: any edit to a CRITICAL path needs a human's explicit OK.
# Critical paths are declared per repo in .claude/critical-paths (one glob per line, # comments).
# Output "ask" -> Claude Code stops and asks the human; the agent can't approve itself.
input="$(cat)"
read_json() { printf '%s' "$input" | node -e 'let s="";process.stdin.on("data",d=>s+=d).on("end",()=>{try{const j=JSON.parse(s);const p=process.argv[1].split(".");let v=j;for(const k of p)v=v?.[k];process.stdout.write(v==null?"":String(v))}catch{}})' "$1"; }

root="${CLAUDE_PROJECT_DIR:-$PWD}"
list="$root/.claude/critical-paths"
[ -f "$list" ] || exit 0

# Bash command on stdin -> repo-relative paths it may write, one per line. Write forms:
# > / >> / &> redirects, rm, mv, cp (target), tee, sed -i, truncate, git checkout/restore.
# fd redirects (2>&1) and paths outside the repo (/tmp, /dev/null) are not writes to the repo.
write_targets() {
  node -e '
const path=require("path"),root=path.resolve(process.argv[1]);let s="";
process.stdin.on("data",d=>s+=d).on("end",()=>{
  const toks=[];let w=null,i=0;const push=()=>{if(w!==null)toks.push({w});w=null};
  while(i<s.length){const c=s[i];
    if(c==="\x27"){const e=s.indexOf("\x27",i+1);w=(w??"")+s.slice(i+1,e<0?s.length:e);i=e<0?s.length:e+1;continue}
    if(c==="\""){let j=i+1,v="";while(j<s.length&&s[j]!=="\""){if(s[j]==="\\")j++;v+=s[j]??"";j++}w=(w??"")+v;i=j+1;continue}
    if(c==="\\"){w=(w??"")+(s[i+1]??"");i+=2;continue}
    if(/\s/.test(c)&&c!=="\n"){push();i++;continue}
    if(c===">"||(c==="&"&&s[i+1]===">")){if(w!==null&&!/^\d+$/.test(w))push();w=null;
      let op=c==="&"?"&>":">";i+=c==="&"?2:1;if(s[i]===">"||s[i]==="|"){i++}if(op===">"&&s[i]==="&"){op=">&";i++}
      toks.push({op});continue}
    if(/[;&|()\n<]/.test(c)){push();toks.push({sep:c});i++;continue}
    w=(w??"")+c;i++}
  push();
  const out=[],add=t=>{if(!t||/^&?-?\d*$/.test(t))return;const a=path.resolve(root,t);if(a.startsWith(root+path.sep))out.push(path.relative(root,a))};
  let seg=[];const flush=()=>{
    let a=seg.filter(t=>!/^\w+=/.test(t));if(a[0]==="sudo")a.shift();const cmd=path.basename(a[0]||""),args=a.slice(1),nonopt=args.filter(t=>!t.startsWith("-"));
    if(["rm","mv","tee","truncate"].includes(cmd))nonopt.forEach(add);
    else if(cmd==="cp")add(nonopt[nonopt.length-1]);
    else if(cmd==="sed"&&args.some(t=>/^-[a-zA-Z]*i/.test(t)||t.startsWith("--in-place")))nonopt.forEach(add);
    else if(cmd==="git"&&["checkout","restore"].includes(nonopt[0]))nonopt.slice(1).forEach(add);
    seg=[]};
  for(let k=0;k<toks.length;k++){const t=toks[k];
    if(t.op){const n=toks[k+1];if(n&&n.w!==undefined){if(!(t.op===">&"&&/^(\d+|-)$/.test(n.w)))add(n.w);k++}}
    else if(t.sep)flush();else seg.push(t.w)}
  flush();process.stdout.write(out.join("\n"))})' "$root"
}

tool="$(read_json tool_name)"
case "$tool" in
  Edit|Write|MultiEdit|NotebookEdit) targets="$(read_json tool_input.file_path)$(read_json tool_input.notebook_path)" ;;
  Bash) targets="$(read_json tool_input.command | write_targets)" ;;
  *) exit 0 ;;
esac

ask() {
  node -e 'console.log(JSON.stringify({hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"ask",
    permissionDecisionReason:process.argv[1]}}))' "$1"
  exit 0
}

while IFS= read -r pattern || [ -n "$pattern" ]; do
  pattern="${pattern%%#*}"; pattern="$(echo "$pattern" | xargs)"; [ -z "$pattern" ] && continue
  while IFS= read -r rel; do
    [ -z "$rel" ] && continue
    rel="${rel#"$root"/}"
    # glob match on the repo-relative path; **/X also matches X at the repo root
    # shellcheck disable=SC2053
    if [[ "$rel" == $pattern ]] || { [[ "$pattern" == '**/'* ]] && [[ "$rel" == ${pattern#'**/'} ]]; }; then
      if [ "$tool" = Bash ]; then
        ask "CRITICAL PATH ($pattern): this command writes $rel, a critical file. Human approval required. Agent: explain why this change is needed and what you verified."
      fi
      ask "CRITICAL PATH ($pattern): $rel is on the critical path. Human approval required. Agent: before applying, explain the change, the risk, and how it will be verified."
    fi
  done <<< "$targets"
done < "$list"
exit 0
